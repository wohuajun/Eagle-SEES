import 'dart:convert';
import 'dart:typed_data';
import 'dart:ui' as ui;

/// 设备事件码，与 Main.cpp 中 Protocol::EVENTMSG 一一对应。
class EdviaEvent {
  static const int camOff = 1;
  static const int calibrating = 2;
  static const int calibSuccess = 3;
  static const int calibFailed = 4;
  static const int learning = 5;
  static const int learnSuccess = 6;
  static const int learnFailed = 7;
  static const int bigDetect = 8;
  static const int smallDetect = 9;
  static const int trendDetect = 10;
  static const int out3dDetect = 11;
  static const int ebikeDetect = 12;
  static const int childDetect = 13;
  static const int stillDetect = 14; // 设备当前未推送，仅预留

  static String name(int code) => switch (code) {
        camOff => '摄像头掉线',
        calibrating => '标定中',
        calibSuccess => '标定成功',
        calibFailed => '标定失败',
        learning => '自学习标定中……',
        learnSuccess => '自学习成功',
        learnFailed => '自学习失败',
        bigDetect => '大区连续遮挡',
        smallDetect => '小区细绳检测',
        trendDetect => '门前趋势检测',
        out3dDetect => '3D 动态检测',
        ebikeDetect => '检测到电动车',
        childDetect => '儿童单独乘梯',
        stillDetect => '门前静态人形告警',
        _ => '未知事件($code)',
      };
}

class DeviceEvent {
  final int code;
  final DateTime time;

  const DeviceEvent(this.code, this.time);

  String get display => '${_time(time)}  [$code] ${EdviaEvent.name(code)}';

  static String _time(DateTime t) =>
      '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}:${t.second.toString().padLeft(2, '0')}';
}

enum LinkStatus { disconnected, connecting, connected }

enum CameraStatus { unknown, online, offline }

class DeviceException implements Exception {
  final String message;

  const DeviceException(this.message);

  @override
  String toString() => message;
}

/// 单帧画面：从设备原有 RTSP 视频流截取的一帧。
class FrameSnapshot {
  final ui.Image image;
  final Uint8List bytes;
  final int width;
  final int height;
  final String timestamp;

  const FrameSnapshot({
    required this.image,
    required this.bytes,
    required this.width,
    required this.height,
    required this.timestamp,
  });

  void dispose() => image.dispose();
}

/// 从 TCP 字节流中拆出完整 JSON 对象（协议无长度头、无分隔符），并返回未闭合尾部。
({List<String> objects, String remainder}) consumeJsonObjects(String buffer) {
  final result = <String>[];
  int depth = 0;
  bool inString = false;
  bool escaped = false;
  int start = -1;
  int consumed = 0;

  for (int i = 0; i < buffer.length; i++) {
    final c = buffer[i];
    if (inString) {
      if (escaped) {
        escaped = false;
      } else if (c == r'\') {
        escaped = true;
      } else if (c == '"') {
        inString = false;
      }
      continue;
    }
    if (c == '"') {
      inString = true;
    } else if (c == '{') {
      if (depth == 0) start = i;
      depth++;
    } else if (c == '}') {
      depth--;
      if (depth == 0 && start >= 0) {
        result.add(buffer.substring(start, i + 1));
        start = -1;
        consumed = i + 1;
      }
      if (depth < 0) depth = 0;
    }
  }
  return (objects: result, remainder: buffer.substring(consumed));
}

Map<String, String> toStringMap(dynamic data) {
  final map = <String, String>{};
  if (data is List) {
    for (final item in data) {
      if (item is Map) {
        item.forEach((k, v) => map[k.toString()] = v?.toString() ?? '');
      }
    }
  } else if (data is Map) {
    data.forEach((k, v) => map[k.toString()] = v?.toString() ?? '');
  }
  return map;
}

String jsonString(Map<String, dynamic> obj) => jsonEncode(obj);
