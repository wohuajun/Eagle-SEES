import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:media_kit/media_kit.dart';
import 'package:media_kit_video/media_kit_video.dart';

/// mpv/ffmpeg 的协议白名单。
///
/// media_kit 默认白名单里没有 `rtsp`/`rtsps`，而设备端 StreamPush 推流地址是
/// `rtsp://127.0.0.1:8554/stream1`，ffmpeg 打开 `rtsp://` 时会报
/// “Protocol 'rtsp' not on whitelist ...”，必须显式加入。
const List<String> rtspProtocolWhitelist = [
  'rtsp',
  'rtsps',
  'rtp',
  'udp',
  'tcp',
  'tls',
  'http',
  'https',
  'crypto',
  'data',
  'file',
];

/// RTSP 实时预览的低延迟 mpv 参数。
///
/// media_kit 初始化 mpv 时默认开启 `cache=yes`、`cache-on-disk=yes`，并按
/// `bufferSize` 预热 demuxer 缓存；对 15fps 的 RTSP 直播来说，这些缓冲会让画面
/// 明显滞后且越播越慢。直播场景应关闭缓存/磁盘缓存与预读，到达即渲染：
/// - `video-sync=desync`：不等音画时基，有帧就显示；
/// - `framedrop=vo`：渲染跟不上时丢弃迟到帧，避免延迟累积；
/// - `interpolation=no`：不做补帧插值，降低渲染开销。
const Map<String, String> rtspLowLatencyProperties = {
  'cache': 'no',
  'cache-on-disk': 'no',
  'demuxer-readahead-secs': '0',
  'demuxer-max-bytes': '262144',
  'demuxer-max-back-bytes': '0',
  'video-sync': 'desync',
  'framedrop': 'vo',
  'interpolation': 'no',
};

/// 在 media_kit 默认 `demuxer-lavf-o` 基础上追加 `fflags=+nobuffer`，
/// 减少 ffmpeg 层内部缓冲（需保留协议白名单，否则 rtsp 无法打开）。
String buildRtspDemuxerLavfOptions() =>
    'seg_max_retry=5,strict=experimental,allowed_extensions=ALL,'
    'protocol_whitelist=[${rtspProtocolWhitelist.join(',')}],'
    'fflags=+nobuffer';

/// 向设备 RTSP 端口发一次 DESCRIBE，返回可直接展示的中文探测结论。
///
/// 用于区分以下几种常见失败：
/// - 端口连接失败：设备上没有 RTSP 服务监听该端口；
/// - 404/454：RTSP 服务在，但当前没有推流（设备端 StreamPush 还没连上/未开始推流）；
/// - 200：服务端已有流，问题在客户端拉流/解码。
Future<String> probeRtspServer({
  required String host,
  required int port,
  String path = '/stream1',
  Duration timeout = const Duration(seconds: 2),
}) async {
  Socket? socket;
  try {
    socket = await Socket.connect(host, port, timeout: timeout);
    socket.add(utf8.encode(
      'DESCRIBE rtsp://$host:$port$path RTSP/1.0\r\n'
      'CSeq: 1\r\n'
      'Accept: application/sdp\r\n'
      'User-Agent: EdivaConfigProbe\r\n\r\n',
    ));
    final response = await utf8.decoder
        .bind(socket.cast<List<int>>())
        .first
        .timeout(timeout);
    final firstLine = response
        .split(RegExp(r'\r?\n'))
        .map((e) => e.trim())
        .firstWhere((e) => e.isNotEmpty, orElse: () => '');
    final match = RegExp(r'RTSP/\d\.\d\s+(\d{3})\s*(.*)').firstMatch(firstLine);
    if (match == null) {
      final shown = firstLine.isEmpty
          ? '空响应'
          : (firstLine.length > 60 ? '${firstLine.substring(0, 60)}…' : firstLine);
      return '端口可连接，但未返回 RTSP 响应（$shown）';
    }
    final code = match.group(1)!;
    final reason = (match.group(2) ?? '').trim();
    if (code == '200') return '200 $reason（RTSP 服务端已有视频流）'.trim();
    if (code == '404' || code == '454') {
      return '$code $reason（RTSP 服务在，但当前没有推流或路径不存在）'.trim();
    }
    return '$code $reason'.trim();
  } on SocketException {
    return '连接失败（$host:$port 无 RTSP 服务）';
  } on TimeoutException {
    return '超时（$host:$port 连接成功但未返回 RTSP 响应）';
  } catch (e) {
    return '探测失败：$e';
  } finally {
    socket?.destroy();
  }
}

/// 匹配设备端原有 RTSP 推流（StreamPush / StreamThread）。
///
/// 设备端把 H.264 数据推送到 edviacfg.ini 的 rtsp_url
/// （默认 `rtsp://127.0.0.1:8554/stream1`，由设备本机 RTSP 服务监听 8554）。
/// App 连接 TCP 11111 后设备置 `rtspPlayIng = true` 开始送帧。
///
/// 拉流后由 mpv 解码，并通过 media_kit_video 的 `VideoController` 输出到
/// Flutter 纹理，实现连续实时预览；同时保留 `screenshot-raw` 供“冻结当前帧”
/// 精确定位标定使用，不依赖任何固件新增接口。
class RtspStream extends ChangeNotifier {
  RtspStream({required this.url});

  final String url;

  Player? _player;
  VideoController? _videoController;
  VoidCallback? _videoIdListener;
  int? _textureId;
  final List<StreamSubscription<dynamic>> _subscriptions = [];
  bool _disposed = false;
  bool _starting = false;
  bool _hasVideo = false;
  bool _reopening = false;
  String? _error;
  int? _width;
  int? _height;
  int _generation = 0;
  DateTime? _lastOpenAttempt;
  final List<String> _logs = [];
  bool _recording = false;
  String? _recordingPath;

  bool get isOpen => _player != null;
  bool get isStarting => _starting;
  bool get hasVideo => _hasVideo;
  bool get isRecording => _recording;
  String? get recordingPath => _recordingPath;

  /// 实时画面使用的 Flutter 纹理 ID，创建后非空。
  int? get textureId => _textureId;

  /// 已有视频参数且实时画面纹理已创建，可在界面显示连续视频。
  bool get hasLiveVideo => _hasVideo && _textureId != null;

  VideoController? get videoController => _videoController;
  String? get error => _error;
  int? get width => _width;
  int? get height => _height;
  List<String> get logs => List.unmodifiable(_logs);

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  void _recordLog(String text) {
    _logs.add('[app] $text');
    if (_logs.length > 60) _logs.removeAt(0);
  }

  void _releaseVideoController() {
    final controller = _videoController;
    final listener = _videoIdListener;
    if (controller != null && listener != null) {
      controller.id.removeListener(listener);
    }
    _videoController = null;
    _videoIdListener = null;
    _textureId = null;
  }

  Future<void> _openPlayer(Player player, int generation) async {
    _lastOpenAttempt = DateTime.now();
    try {
      await player.open(Media(url), play: true);
    } catch (e) {
      if (!_disposed && generation == _generation) {
        _error = '打开 RTSP 视频流失败：$e';
        _notify();
      }
    }
  }

  /// 启动（或重新启动）RTSP 拉流。
  ///
  /// 返回后视频帧可能仍在缓冲，需配合 [waitUntilReady] 判定首帧是否就绪。
  Future<void> start() async {
    if (_disposed || _starting) return;
    _starting = true;
    _notify();
    int generation = _generation;
    try {
      await stop();
      if (_disposed) return;

      generation = ++_generation;
      final player = Player(
        configuration: const PlayerConfiguration(
          muted: true,
          vo: 'null',
          logLevel: MPVLogLevel.info,
          bufferSize: 512 * 1024,
          protocolWhitelist: rtspProtocolWhitelist,
        ),
      );
      _player = player;
      _releaseVideoController();
      _hasVideo = false;
      _width = null;
      _height = null;
      _error = null;
      _reopening = false;
      _lastOpenAttempt = null;
      _textureId = null;
      _logs.clear();

      void guard(void Function() action) {
        if (_disposed || generation != _generation) return;
        action();
      }

      // media_kit 默认 --vid=no（仅音频），这里显式开启视频解码。
      final platform = player.platform;
      if (platform is NativePlayer) {
        try {
          await platform.setProperty('vid', 'auto');
          await platform.setProperty('aid', 'no');
        } catch (_) {}
        // 局域网 WiFi 下 RTSP 优先走 TCP，避免 UDP 丢包。
        try {
          await platform.setProperty('rtsp-transport', 'tcp');
        } catch (_) {}
        // 直播低延迟：关闭 media_kit 默认的 demuxer 缓存/磁盘缓存与预读，
        // 到达即显示，避免画面滞后越积越大。
        for (final entry in rtspLowLatencyProperties.entries) {
          try {
            await platform.setProperty(entry.key, entry.value);
          } catch (_) {}
        }
        // 减少 ffmpeg 层内部缓冲（保留协议白名单）。
        try {
          await platform.setProperty(
            'demuxer-lavf-o',
            buildRtspDemuxerLavfOptions(),
          );
        } catch (_) {}
      }

      // 挂载 VideoController：mpv 解码后的画面写入 Flutter 纹理，供界面连续显示。
      // 必须在 open 之前创建——media_kit 的 open() 会等待 VideoController 初始化完成，
      // 确保 mpv 的 vo 已切换为 gpu / libmpv 后再开始拉流。
      final controller = VideoController(
        player,
        configuration: VideoControllerConfiguration(
          vo: Platform.isAndroid ? 'gpu' : 'libmpv',
          hwdec: Platform.isAndroid ? 'auto-safe' : 'auto',
        ),
      );
      _videoController = controller;
      _textureId = controller.id.value;

      void onTextureIdChanged() {
        guard(() {
          final id = controller.id.value;
          if (_textureId == id) return;
          _textureId = id;
          _recordLog(
            id == null ? '视频纹理已释放' : '实时画面纹理就绪（textureId=$id）',
          );
          _notify();
        });
      }

      _videoIdListener = onTextureIdChanged;
      controller.id.addListener(onTextureIdChanged);

      // VideoController 内部通过 addPostFrameCallback 创建原生纹理；
      // 这里主动请求一帧，避免界面空闲时 open() 一直等待 VideoController 初始化。
      WidgetsBinding.instance.scheduleFrame();

      _subscriptions.addAll([
        player.stream.log.listen((log) {
          guard(() {
            final text = log.text.trim();
            if (text.isEmpty) return;
            _logs.add('[${log.level}] $text');
            if (_logs.length > 60) _logs.removeAt(0);
            // 出帧前实时刷新诊断日志；出帧后仅记录，避免频繁重建界面。
            if (!_hasVideo || log.level == 'error') _notify();
          });
        }),
        player.stream.error.listen((msg) {
          guard(() {
            _error = msg.trim();
            _notify();
          });
        }),
        player.stream.videoParams.listen((params) {
          guard(() {
            final w = params.w ?? params.dw ?? 0;
            final h = params.h ?? params.dh ?? 0;
            if (w > 0 && h > 0) {
              _width = w;
              _height = h;
              _hasVideo = true;
              _error = null;
              _notify();
            }
          });
        }),
        player.stream.completed.listen((done) {
          guard(() {
            if (done) {
              _hasVideo = false;
              _error = 'RTSP 视频流已中断，请检查设备摄像头与 RTSP 服务';
              _notify();
            }
          });
        }),
      ]);

      await _openPlayer(player, generation);
    } catch (e) {
      if (!_disposed && generation == _generation) {
        _error = '启动 RTSP 拉流失败：$e';
        _notify();
      }
    } finally {
      _starting = false;
      _notify();
    }
  }

  /// 先停止再重新启动拉流，用于连接中断或状态异常后的重试。
  Future<void> restart() async {
    await stop();
    await start();
  }

  /// 轮询等待视频参数/首帧就绪。
  ///
  /// 设备端 StreamThread 推流初始化失败时每 5 秒重试一次，而 RTSP 服务在还没有
  /// 发布者时 DESCRIBE 会返回 404/454，mpv 会立即失败并停止重试；因此这里在
  /// 超时前自动重新发起 `open`，覆盖设备刚建立 TCP 连接、推流尚未就绪的窗口。
  Future<bool> waitUntilReady({
    Duration timeout = const Duration(seconds: 16),
  }) async {
    final sw = Stopwatch()..start();
    while (!_disposed && sw.elapsed < timeout) {
      final player = _player;
      if (player == null && !_starting) return false;
      if (_hasVideo && player != null) return true;
      if (player != null && !_starting && !_reopening) {
        final last = _lastOpenAttempt;
        final sinceAttempt = last == null
            ? const Duration(seconds: 99)
            : DateTime.now().difference(last);
        final retryAfter = _error != null
            ? const Duration(milliseconds: 1500)
            : const Duration(seconds: 4);
        if (sinceAttempt >= retryAfter) {
          _reopening = true;
          final generation = _generation;
          _recordLog('重新尝试打开视频流（第 ${((sw.elapsedMilliseconds) / 1000).toStringAsFixed(1)} 秒）');
          _error = null;
          _notify();
          Future<void>(() async {
            try {
              if (!_disposed && generation == _generation) {
                await _openPlayer(player, generation);
              }
            } finally {
              _reopening = false;
            }
          });
        }
      }
      await Future<void>.delayed(const Duration(milliseconds: 150));
    }
    return !_disposed && _hasVideo && _player != null;
  }

  /// 截取当前解码帧（JPEG 字节）。流刚启动或正在缓冲时会重试。
  Future<Uint8List?> capture({
    int attempts = 8,
    Duration interval = const Duration(milliseconds: 250),
  }) async {
    for (var i = 0; i < attempts; i++) {
      if (_disposed) return null;
      final player = _player;
      if (player == null) return null;
      try {
        final bytes = await player.screenshot(format: 'image/jpeg');
        if (bytes != null && bytes.isNotEmpty) {
          _hasVideo = true;
          _error = null;
          _notify();
          return bytes;
        }
      } catch (e) {
        _error = '截取画面失败：$e';
      }
      if (i + 1 < attempts) {
        await Future<void>.delayed(interval);
      }
    }
    return null;
  }

  /// 开始将当前 RTSP 流录制到 [path]。
  ///
  /// 通过 mpv 的 `stream-record` 属性直接把拉到的原始码流转封装写文件，
  /// 不重新编码，CPU 占用低且画质与推流一致。
  Future<bool> startRecording(String path) async {
    if (_disposed || _recording) return false;
    final player = _player;
    final platform = player?.platform;
    if (player == null || platform is! NativePlayer || !_hasVideo) return false;
    try {
      await platform.setProperty('stream-record', path);
      _recording = true;
      _recordingPath = path;
      _recordLog('开始录像：$path');
      _notify();
      return true;
    } catch (e) {
      _error = '开始录像失败：$e';
      _notify();
      return false;
    }
  }

  /// 停止录像并返回录像文件路径（未在录像时返回 null）。
  Future<String?> stopRecording() async {
    final path = _recordingPath;
    final wasRecording = _recording;
    _recording = false;
    _recordingPath = null;
    if (!wasRecording) return null;
    try {
      final platform = _player?.platform;
      if (platform is NativePlayer) {
        await platform.setProperty('stream-record', '');
      }
    } catch (_) {}
    // 给 mpv 一点时间把封装的尾部数据刷入文件。
    await Future<void>.delayed(const Duration(milliseconds: 300));
    _recordLog('停止录像：${path ?? ''}');
    _notify();
    return path;
  }

  /// 停止拉流并释放 mpv 资源。
  Future<void> stop() async {
    _generation++;
    if (_recording) {
      try {
        final platform = _player?.platform;
        if (platform is NativePlayer) {
          await platform.setProperty('stream-record', '');
        }
      } catch (_) {}
      _recording = false;
      _recordingPath = null;
    }
    final subs = List<StreamSubscription<dynamic>>.of(_subscriptions);
    _subscriptions.clear();
    for (final sub in subs) {
      await sub.cancel();
    }
    final player = _player;
    _player = null;
    _releaseVideoController();
    _hasVideo = false;
    _reopening = false;
    _lastOpenAttempt = null;
    _width = null;
    _height = null;
    _error = null;
    _logs.clear();
    if (player != null) {
      try {
        await player.dispose();
      } catch (_) {}
    }
    _notify();
  }

  @override
  void dispose() {
    _disposed = true;
    _generation++;
    for (final sub in _subscriptions) {
      sub.cancel();
    }
    _subscriptions.clear();
    final player = _player;
    _player = null;
    if (_recording) {
      try {
        final platform = player?.platform;
        if (platform is NativePlayer) {
          unawaited(platform.setProperty(
            'stream-record',
            '',
            waitForInitialization: false,
          ));
        }
      } catch (_) {}
      _recording = false;
      _recordingPath = null;
    }
    _releaseVideoController();
    if (player != null) {
      player.dispose();
    }
    super.dispose();
  }
}
