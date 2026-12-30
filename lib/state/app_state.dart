import 'dart:async';
import 'dart:io' show Directory, Platform, Socket;
import 'dart:ui';

import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';

import '../protocol/device_client.dart';
import '../protocol/edvia_protocol.dart';
import '../protocol/rtsp_stream.dart';
import '../services/system_launcher.dart';

enum RecordStartResult { started, noStream, permissionDenied, failed }

class AppState extends ChangeNotifier {
  final DeviceClient client = DeviceClient();

  static const String defaultHost = '192.168.100.1';
  static const int defaultPort = 11111;
  static const int defaultRtspPort = 8554;
  static const String rtspPath = '/stream1';
  static const Duration _rtspReadyTimeout = Duration(seconds: 16);

  String host = defaultHost;
  int port = defaultPort;

  late final RtspStream rtsp = RtspStream(url: rtspUrl);

  String get rtspUrl => 'rtsp://$host:$defaultRtspPort$rtspPath';

  Map<String, String> hostInfo = {};
  Map<String, String> sysConfig = {};
  Map<String, String> dlConfig = {};
  FrameSnapshot? snapshot;
  DateTime? snapshotTime;
  bool busy = false;
  bool manualMode = false;
  /// 是否处于地坎自学习过程中（监控页据此显示“自学习中……”）。
  bool autoLearning = false;
  String? message;
  String? error;

  String? _recordingName;
  DateTime? _recordStartedAt;
  Timer? _recordTimer;

  /// 录像保存目录提供函数（测试时可替换为临时目录）。
  Future<Directory> Function()? recordingDirectoryProvider;

  bool get isRecording => rtsp.isRecording;
  String? get recordingName => _recordingName;
  Duration get recordingElapsed => _recordStartedAt == null
      ? Duration.zero
      : DateTime.now().difference(_recordStartedAt!);

  AppState() {
    rtsp.addListener(notifyListeners);
    client.linkStatus.addListener(notifyListeners);
    client.cameraStatus.addListener(notifyListeners);
    client.events.listen((_) => notifyListeners());
  }

  LinkStatus get linkStatus => client.linkStatus.value;
  CameraStatus get cameraStatus => client.cameraStatus.value;
  bool get isConnected => linkStatus == LinkStatus.connected;
  List<DeviceEvent> get eventLog => client.eventLog;

  /// 是否处于“冻结当前帧”模式（显示截取的单帧而不是实时预览）。
  bool get hasFrozenFrame => snapshot != null;

  /// 是否已可显示连续实时画面。
  bool get hasLiveTexture => rtsp.hasLiveVideo;

  int get frameWidth =>
      int.tryParse(sysConfig['out_width'] ?? '') ??
      rtsp.width ??
      snapshot?.width ??
      int.tryParse(sysConfig['camWidth'] ?? '') ??
      640;

  int get frameHeight =>
      int.tryParse(sysConfig['out_height'] ?? '') ??
      rtsp.height ??
      snapshot?.height ??
      int.tryParse(sysConfig['camHeight'] ?? '') ??
      480;

  Rect? get dikanRect => _rectFrom(
        dlConfig['dk_x1'],
        dlConfig['dk_y1'],
        dlConfig['dk_x2'],
        dlConfig['dk_y2'],
      );

  Rect? get stillRect => _rectFrom(
        dlConfig['stillLeftX'],
        dlConfig['stillLeftY'],
        dlConfig['stillRightX'],
        dlConfig['stillRightY'],
      );

  static Rect? _rectFrom(String? x1, String? y1, String? x2, String? y2) {
    final a = int.tryParse(x1 ?? '');
    final b = int.tryParse(y1 ?? '');
    final c = int.tryParse(x2 ?? '');
    final d = int.tryParse(y2 ?? '');
    if (a == null || b == null || c == null || d == null) return null;
    if (a == 0 && b == 0 && c == 0 && d == 0) return null;
    return Rect.fromLTRB(
      a.toDouble(),
      b.toDouble(),
      c.toDouble(),
      d.toDouble(),
    );
  }

  void _setMessage(String msg, {bool isError = false}) {
    message = msg;
    error = isError ? msg : null;
    notifyListeners();
  }

  String _rtspFailureMessage() {
    final raw = rtsp.error?.replaceAll(RegExp(r'\s+'), ' ').trim();
    final detail = (raw == null || raw.isEmpty)
        ? ''
        : '（${raw.length > 160 ? '${raw.substring(0, 160)}…' : raw}）';
    return '未能从设备 RTSP 视频流获取实时画面：$rtspUrl$detail。'
        '请确认设备摄像头在线、设备端 RTSP 服务已在 $defaultRtspPort 端口提供 $rtspPath 路径，且手机仍连接设备热点。';
  }

  Future<bool> _isPortOpen(int p) async {
    try {
      final socket = await Socket.connect(host, p, timeout: const Duration(milliseconds: 900));
      socket.destroy();
      return true;
    } catch (_) {
      return false;
    }
  }

  /// 失败时探测设备端 RTSP 常见端口（配置端口 8554 与标准端口 554），
  /// 并向 8554 发送一次 RTSP DESCRIBE，区分“端口不对/服务未启动”和“服务在但没推流”。
  Future<String> _rtspFailureWithProbe() async {
    final base = _rtspFailureMessage();
    final ports = <int>[defaultRtspPort, 554];
    final opened = await Future.wait(ports.map(_isPortOpen));
    final probe = List.generate(
      ports.length,
      (i) => '${ports[i]} ${opened[i] ? '可连接' : '不可连接'}',
    ).join('，');
    final describe = await probeRtspServer(
      host: host,
      port: defaultRtspPort,
      path: rtspPath,
    );
    return '$base\n端口探测：$probe。\nRTSP 探测：$describe';
  }

  Future<void> connect() async {
    host = defaultHost;
    port = defaultPort;
    busy = true;
    snapshot?.dispose();
    snapshot = null;
    snapshotTime = null;
    _setMessage('正在连接 $host:$port ...');
    try {
      await client.connect(host, port);
      await refreshConfigs();
      if (!isConnected) return;
      // 推流建立期间不显示文字提示，由取景窗口内的缓冲图标表示等待状态。
      notifyListeners();
      await rtsp.start();
      final ready = await rtsp.waitUntilReady(timeout: _rtspReadyTimeout);
      if (!isConnected) return;
      if (ready) {
        client.cameraStatus.value = CameraStatus.online;
        final size = (rtsp.width != null && rtsp.height != null)
            ? '（${rtsp.width}×${rtsp.height}）'
            : '';
        _setMessage('已连接设备，RTSP 实时画面已就绪$size');
      } else {
        client.cameraStatus.value = CameraStatus.offline;
        _setMessage(await _rtspFailureWithProbe(), isError: true);
      }
    } catch (e) {
      unawaited(rtsp.stop());
      _setMessage('连接失败：$e', isError: true);
    } finally {
      busy = false;
      notifyListeners();
    }
  }

  void disconnect() {
    snapshot?.dispose();
    snapshot = null;
    snapshotTime = null;
    manualMode = false;
    autoLearning = false;
    _recordTimer?.cancel();
    _recordTimer = null;
    _recordStartedAt = null;
    unawaited(rtsp.stop());
    client.disconnect();
    _setMessage('已断开连接');
  }

  Future<Directory> _defaultRecordingDirectory() async {
    Directory? base;
    if (Platform.isAndroid) {
      base = await getExternalStorageDirectory();
    }
    base ??= await getApplicationDocumentsDirectory();
    final dir = Directory('${base.path}${Platform.pathSeparator}recordings');
    if (!await dir.exists()) await dir.create(recursive: true);
    return dir;
  }

  /// 开始把当前 RTSP 实时流录制到本地 MP4 文件。
  Future<RecordStartResult> startRecording() async {
    if (!isConnected) {
      _setMessage('请先连接设备', isError: true);
      return RecordStartResult.failed;
    }
    if (rtsp.isRecording) return RecordStartResult.started;
    if (busy) return RecordStartResult.failed;
    if (!rtsp.isOpen || !rtsp.hasVideo) {
      _setMessage('当前没有可录制的实时画面，请稍候重试', isError: true);
      return RecordStartResult.noStream;
    }
    busy = true;
    notifyListeners();
    try {
      final granted = await requestRecordPermission();
      if (!granted) {
        _setMessage('未获得存储权限，无法保存录像', isError: true);
        return RecordStartResult.permissionDenied;
      }
      final dir = await (recordingDirectoryProvider ??
          _defaultRecordingDirectory)();
      if (!await dir.exists()) await dir.create(recursive: true);
      final now = DateTime.now();
      String two(int v) => v.toString().padLeft(2, '0');
      final name = 'edvia_${now.year}${two(now.month)}${two(now.day)}_'
          '${two(now.hour)}${two(now.minute)}${two(now.second)}.mp4';
      final path = '${dir.path}${Platform.pathSeparator}$name';
      final ok = await rtsp.startRecording(path);
      if (!ok) {
        _setMessage('开始录像失败，请确认实时画面正常后重试', isError: true);
        return RecordStartResult.failed;
      }
      _recordingName = name;
      _recordStartedAt = now;
      _recordTimer?.cancel();
      _recordTimer = Timer.periodic(const Duration(seconds: 1), (_) {
        if (rtsp.isRecording) notifyListeners();
      });
      _setMessage('开始录像：$name');
      return RecordStartResult.started;
    } catch (e) {
      _setMessage('开始录像失败：$e', isError: true);
      return RecordStartResult.failed;
    } finally {
      busy = false;
      notifyListeners();
    }
  }

  /// 停止录像并返回录像文件路径（未在录像时返回 null）。
  Future<String?> stopRecording() async {
    _recordTimer?.cancel();
    _recordTimer = null;
    busy = true;
    notifyListeners();
    try {
      final path = await rtsp.stopRecording();
      _recordStartedAt = null;
      if (path != null) {
        _setMessage('录像已保存：${_recordingName ?? path}');
      }
      return path;
    } finally {
      busy = false;
      notifyListeners();
    }
  }

  Future<void> refreshConfigs() async {
    if (!isConnected) return;
    final info = await client.hostInfo();
    final sys = await client.parConfig();
    final dl = await client.dlConfig();
    hostInfo = info;
    sysConfig = sys;
    dlConfig = dl;
    final explicit = info['camOnline'] ?? sys['camOnline'];
    if (explicit == '1') {
      client.cameraStatus.value = CameraStatus.online;
    } else if (explicit == '0') {
      client.cameraStatus.value = CameraStatus.offline;
    }
    notifyListeners();
  }

  void _storeFrame(FrameSnapshot frame) {
    final old = snapshot;
    snapshot = frame;
    snapshotTime = DateTime.now();
    old?.dispose();
  }

  /// 从 RTSP 当前解码帧截取一帧；失败时抛出带排查信息的异常。
  Future<FrameSnapshot> _grabFrame() async {
    if (!rtsp.isOpen || !rtsp.hasVideo) {
      throw DeviceException(_rtspFailureMessage());
    }
    final bytes = await rtsp.capture();
    if (bytes == null || bytes.isEmpty) {
      throw DeviceException(_rtspFailureMessage());
    }
    final Codec codec = await instantiateImageCodec(bytes);
    final FrameInfo frame = await codec.getNextFrame();
    final now = DateTime.now();
    return FrameSnapshot(
      image: frame.image,
      bytes: bytes,
      width: frame.image.width,
      height: frame.image.height,
      timestamp:
          '${now.hour.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')}:${now.second.toString().padLeft(2, '0')}',
    );
  }

  /// 从 RTSP 当前解码帧截取一帧作为冻结画面。
  Future<bool> captureFrame() async {
    if (!isConnected) {
      _setMessage('请先连接设备', isError: true);
      return false;
    }
    if (busy) return false;
    busy = true;
    notifyListeners();
    try {
      if (!rtsp.isOpen || !rtsp.hasVideo) {
        await rtsp.restart();
        final ready = await rtsp.waitUntilReady(timeout: _rtspReadyTimeout);
        if (!ready) {
          client.cameraStatus.value = CameraStatus.offline;
          _setMessage(await _rtspFailureWithProbe(), isError: true);
          return false;
        }
      }
      final frame = await _grabFrame();
      _storeFrame(frame);
      client.cameraStatus.value = CameraStatus.online;
      _setMessage(
        '已冻结当前画面（${frame.width}×${frame.height}），可拖拽标定；点击「恢复实时预览」继续观看实时画面',
      );
      return true;
    } catch (e) {
      final raw = rtsp.error?.trim();
      final detail = (raw == null || raw.isEmpty) ? '$e' : raw;
      _setMessage(
        '冻结当前帧失败：$detail；实时预览不受影响，可直接在实时画面上拖拽标定或输入坐标',
        isError: true,
      );
      return false;
    } finally {
      busy = false;
      notifyListeners();
    }
  }

  /// 退出冻结帧，恢复 RTSP 实时预览。
  void resumeLivePreview() {
    if (snapshot == null) return;
    snapshot?.dispose();
    snapshot = null;
    snapshotTime = null;
    _setMessage('已恢复 RTSP 实时预览');
  }

  /// 验证摄像头在线：以设备 RTSP 实时视频流能否正常出帧为准。
  Future<bool> verifyCamera() async {
    if (!isConnected) return false;
    if (busy) return false;
    busy = true;
    notifyListeners();
    try {
      if (!rtsp.isOpen || !rtsp.hasVideo) {
        await rtsp.restart();
        final ready = await rtsp.waitUntilReady(timeout: _rtspReadyTimeout);
        if (!ready) {
          client.cameraStatus.value = CameraStatus.offline;
          _setMessage(await _rtspFailureWithProbe(), isError: true);
          return false;
        }
      }
      client.cameraStatus.value = CameraStatus.online;
      final size = (rtsp.width != null && rtsp.height != null)
          ? '（${rtsp.width}×${rtsp.height}）'
          : '';
      _setMessage('摄像头在线：RTSP 实时视频流正常$size');
      return true;
    } catch (e) {
      client.cameraStatus.value = CameraStatus.offline;
      _setMessage(await _rtspFailureWithProbe(), isError: true);
      return false;
    } finally {
      busy = false;
      notifyListeners();
    }
  }

  Future<bool> startAutoLearn() async {
    busy = true;
    autoLearning = true;
    _setMessage('已下发自学习命令，等待设备完成…');
    notifyListeners();
    var ok = false;
    try {
      final code = await client.runAndWaitForEvent(
        client.sendLearn,
        success: EdviaEvent.learnSuccess,
        failures: {EdviaEvent.learnFailed, EdviaEvent.calibFailed, EdviaEvent.calibSuccess},
      );
      if (code == EdviaEvent.learnSuccess || code == EdviaEvent.calibSuccess) {
        manualMode = false;
        await refreshConfigs();
        ok = true;
        _setMessage('自学习成功，已更新地坎区域');
      } else {
        // 失败时不向用户弹出通用错误提示，仅结束自学习状态。
        _setMessage('自学习未完成');
      }
    } catch (e) {
      _setMessage('自学习未完成：$e');
    } finally {
      autoLearning = false;
      busy = false;
      notifyListeners();
    }
    return ok;
  }

  Future<void> startManualCalibration() async {
    busy = true;
    _setMessage('正在进入手动标定模式…');
    notifyListeners();
    try {
      final code = await client.runAndWaitForEvent(
        client.sendManual,
        success: EdviaEvent.calibrating,
        failures: {EdviaEvent.calibFailed},
      );
      if (code == EdviaEvent.calibrating) {
        manualMode = true;
        _setMessage('已进入标定模式，请在实时画面上拖拽地坎矩形或输入坐标');
      } else {
        _setMessage('进入标定模式失败', isError: true);
      }
    } catch (e) {
      _setMessage('标定异常：$e', isError: true);
    } finally {
      busy = false;
      notifyListeners();
    }
  }

  Future<void> saveDikan(Rect rect) async {
    final w = frameWidth;
    final h = frameHeight;
    final x1 = rect.left.round();
    final y1 = rect.top.round();
    final x2 = rect.right.round();
    final y2 = rect.bottom.round();
    if (x1 < 0 || y1 < 120 || y1 > 320 || x2 > w || y2 > h || y2 - y1 < 5 || x2 <= x1) {
      _setMessage('地坎标定要求：120 ≤ y1 ≤ 320，y2-y1 ≥ 5，且框在画面内', isError: true);
      return;
    }
    busy = true;
    _setMessage('正在保存地坎区域…');
    notifyListeners();
    try {
      final code = await client.runAndWaitForEvent(
        () => client.sendCalibrate('$x1', '$y1', '$x2', '$y2', save: true),
        success: EdviaEvent.calibSuccess,
        failures: {EdviaEvent.calibFailed},
      );
      if (code == EdviaEvent.calibSuccess) {
        manualMode = false;
        await refreshConfigs();
        _setMessage('地坎区域保存成功');
      } else {
        _setMessage('标定未通过，请重新进入手动标定并调整坐标', isError: true);
      }
    } catch (e) {
      _setMessage('保存地坎区域失败：$e', isError: true);
    } finally {
      busy = false;
      notifyListeners();
    }
  }

  Future<void> cancelCalibration() async {
    client.sendCalibrate('', '', '', '', save: false);
    manualMode = false;
    _setMessage('已退出标定模式');
  }

  Future<void> saveStill(Rect rect, {int? trendDist}) async {
    final w = frameWidth;
    final h = frameHeight;
    final left = rect.left.round();
    final top = rect.top.round();
    final right = rect.right.round();
    final bottom = rect.bottom.round();
    if (left < 0 || top < 0 || right > w || bottom > h ||
        right - left < 10 || bottom - top < 10) {
      _setMessage('静态区域要求：完整位于画面内且宽高 ≥ 10 像素', isError: true);
      return;
    }
    busy = true;
    _setMessage('正在保存设置…');
    notifyListeners();
    try {
      await client.updateDl('stillLeftX', '$left');
      await client.updateDl('stillLeftY', '$top');
      await client.updateDl('stillRightX', '$right');
      await client.updateDl('stillRightY', '$bottom');
      if (trendDist != null) {
        await client.updateDl('trendDist', '${trendDist.clamp(10, 200)}');
      }
      await refreshConfigs();
      _setMessage('静态区域与趋势距离已保存，请确认检测开关状态');
    } catch (e) {
      _setMessage('保存设置失败：$e', isError: true);
    } finally {
      busy = false;
      notifyListeners();
    }
  }

  Future<void> setConfig(String key, String value) async {
    busy = true;
    notifyListeners();
    try {
      if (_dlConfigKeys.contains(key)) {
        await client.updateDl(key, value);
      } else {
        await client.updateCfg(key, value);
      }
      await refreshConfigs();
      _setMessage('参数 $key 已更新为 $value');
    } catch (e) {
      _setMessage('更新 $key 失败：$e', isError: true);
    } finally {
      busy = false;
      notifyListeners();
    }
  }

  void setLocalDikanRect(Rect rect) {
    dlConfig = {
      ...dlConfig,
      'dk_x1': '${rect.left.round()}',
      'dk_y1': '${rect.top.round()}',
      'dk_x2': '${rect.right.round()}',
      'dk_y2': '${rect.bottom.round()}',
    };
    notifyListeners();
  }

  void setLocalTrendDist(int value) {
    dlConfig = {...dlConfig, 'trendDist': '$value'};
    notifyListeners();
  }

  void setLocalStillRect(Rect rect) {
    dlConfig = {
      ...dlConfig,
      'stillLeftX': '${rect.left.round()}',
      'stillLeftY': '${rect.top.round()}',
      'stillRightX': '${rect.right.round()}',
      'stillRightY': '${rect.bottom.round()}',
    };
    notifyListeners();
  }

  static const Set<String> _dlConfigKeys = {
    'out3DTotle',
    'out3DBinary',
    'out3DBreak',
    'out3DOffset',
    'trendDist',
    'stillLeftX',
    'stillLeftY',
    'stillRightX',
    'stillRightY',
  };

  @override
  void dispose() {
    _recordTimer?.cancel();
    _recordTimer = null;
    rtsp.removeListener(notifyListeners);
    rtsp.dispose();
    snapshot?.dispose();
    client.dispose();
    super.dispose();
  }
}
