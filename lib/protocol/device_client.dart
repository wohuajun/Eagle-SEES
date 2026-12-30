import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';

import 'edvia_protocol.dart';

class _PendingRequest {
  final String type;
  final Completer<Map<String, dynamic>> completer;

  const _PendingRequest(this.type, this.completer);
}

/// RV1106 TCP 11111 客户端：心跳、粘包重组、请求/响应匹配、事件推送。
/// 视频画面由设备原有 RTSP 推流提供（RtspStream）。
class DeviceClient {
  Socket? _socket;
  Timer? _heartbeat;
  String _buffer = '';
  final List<_PendingRequest> _pending = [];
  final StreamController<int> _eventController = StreamController<int>.broadcast();

  final ValueNotifier<LinkStatus> linkStatus = ValueNotifier(LinkStatus.disconnected);
  final ValueNotifier<CameraStatus> cameraStatus = ValueNotifier(CameraStatus.unknown);
  final List<DeviceEvent> eventLog = [];

  Stream<int> get events => _eventController.stream;

  bool get isConnected => linkStatus.value == LinkStatus.connected;

  Future<void> connect(String host, int port) async {
    disconnect();
    linkStatus.value = LinkStatus.connecting;
    try {
      final socket = await Socket.connect(host, port, timeout: const Duration(seconds: 5));
      _socket = socket;
      _buffer = '';
      linkStatus.value = LinkStatus.connected;
      cameraStatus.value = CameraStatus.unknown;
      socket.listen(
        _onData,
        onError: (Object error) => _drop(),
        onDone: _drop,
        cancelOnError: true,
      );
      _heartbeat = Timer.periodic(const Duration(seconds: 8), (_) {
        _writeRaw(const {'request': 'heartbeat'});
      });
    } catch (_) {
      linkStatus.value = LinkStatus.disconnected;
      rethrow;
    }
  }

  void disconnect() {
    _heartbeat?.cancel();
    _heartbeat = null;
    final socket = _socket;
    _socket = null;
    socket?.close();
    _buffer = '';
    for (final p in _pending) {
      if (!p.completer.isCompleted) {
        p.completer.completeError(const DeviceException('设备连接已断开'));
      }
    }
    _pending.clear();
    linkStatus.value = LinkStatus.disconnected;
    cameraStatus.value = CameraStatus.unknown;
  }

  void _drop() {
    if (_socket == null) return;
    disconnect();
  }

  void _writeRaw(Map<String, dynamic> obj) {
    final socket = _socket;
    if (socket == null || !isConnected) {
      throw const DeviceException('尚未连接设备');
    }
    socket.add(utf8.encode(jsonEncode(obj)));
  }

  void _onData(Uint8List data) {
    _buffer += utf8.decode(data, allowMalformed: true);
    final parsed = consumeJsonObjects(_buffer);
    _buffer = parsed.remainder;
    for (final raw in parsed.objects) {
      _handleJson(raw);
    }
  }

  void _handleJson(String raw) {
    Map<String, dynamic> msg;
    try {
      msg = jsonDecode(raw) as Map<String, dynamic>;
    } catch (_) {
      return;
    }
    final type = msg['type']?.toString() ?? '';
    if (type == 'push') {
      final code = int.tryParse(msg['msg']?.toString() ?? '');
      if (code == null) return;
      final event = DeviceEvent(code, DateTime.now());
      eventLog.add(event);
      if (eventLog.length > 200) eventLog.removeAt(0);
      if (code == EdviaEvent.camOff) {
        cameraStatus.value = CameraStatus.offline;
      } else if (code == EdviaEvent.calibSuccess ||
          code == EdviaEvent.learnSuccess ||
          code == EdviaEvent.trendDetect ||
          code == EdviaEvent.bigDetect ||
          code == EdviaEvent.smallDetect) {
        if (cameraStatus.value != CameraStatus.online) {
          cameraStatus.value = CameraStatus.online;
        }
      }
      _eventController.add(code);
      return;
    }
    if (type == 'HEARTBEAT') return; // 心跳为即发即忘，不占请求队列
    for (int i = 0; i < _pending.length; i++) {
      if (_pending[i].type == type) {
        final p = _pending.removeAt(i);
        if (!p.completer.isCompleted) p.completer.complete(msg);
        return;
      }
    }
  }

  Future<Map<String, dynamic>> _request(
    String type,
    Map<String, dynamic> payload, {
    Duration timeout = const Duration(seconds: 5),
  }) async {
    final completer = Completer<Map<String, dynamic>>();
    _pending.add(_PendingRequest(type, completer));
    try {
      _writeRaw(payload);
    } catch (e) {
      _pending.removeWhere((p) => p.completer == completer);
      rethrow;
    }
    try {
      return await completer.future.timeout(timeout);
    } on TimeoutException {
      _pending.removeWhere((p) => p.completer == completer);
      throw DeviceException('等待 $type 响应超时（请确认设备固件支持该接口）');
    }
  }

  Future<Map<String, String>> hostInfo() async =>
      toStringMap((await _request('HOSTINFO', const {'request': 'hostinfo'}))['data']);

  Future<Map<String, String>> parConfig() async =>
      toStringMap((await _request('PARCONFIG', const {'request': 'parconfig'}))['data']);

  Future<Map<String, String>> dlConfig() async =>
      toStringMap((await _request('PARDL', const {'request': 'pardl'}))['data']);

  Future<void> updateCfg(String key, String value) async {
    await _request('UPDATECFG', {'updatecfg': {key: value}});
  }

  Future<void> updateDl(String key, String value) async {
    await _request('UPDATEDL', {'updatedl': {key: value}});
  }

  void sendLearn() => _writeRaw(const {'request': 'learn'});
  void sendManual() => _writeRaw(const {'request': 'manual'});
  void sendReboot() => _writeRaw(const {'request': 'reboot'});

  void sendCalibrate(String x1, String y1, String x2, String y2, {required bool save}) {
    _writeRaw({
      'calibrate': {
        'isSave': save ? '1' : '0',
        if (save) ...{
          'dikan_x1': x1,
          'dikan_y1': y1,
          'dikan_x2': x2,
          'dikan_y2': y2,
        },
      },
    });
  }

  void sendWifi(String ssid, String password) {
    _writeRaw({'wifi': {'wifiName': ssid, 'wifiPwd': password}});
  }

  /// 先订阅事件再发命令，避免事件推送早于监听造成漏判。
  Future<int> runAndWaitForEvent(
    void Function() command, {
    required int success,
    required Set<int> failures,
    Duration timeout = const Duration(seconds: 12),
  }) async {
    final completer = Completer<int>();
    StreamSubscription<int>? sub;
    sub = events.listen((code) {
      if (code == success || failures.contains(code)) {
        if (!completer.isCompleted) completer.complete(code);
      }
    });
    try {
      command();
      return await completer.future.timeout(timeout, onTimeout: () {
        throw const DeviceException('等待设备事件超时，请检查设备状态');
      });
    } finally {
      await sub.cancel();
    }
  }

  void dispose() {
    disconnect();
    _eventController.close();
    linkStatus.dispose();
    cameraStatus.dispose();
  }
}
