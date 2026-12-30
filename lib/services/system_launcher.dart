import 'package:flutter/services.dart';

const MethodChannel _channel = MethodChannel('edvia/system');

/// 打开系统 WiFi 设置（Android 直达 WLAN 列表；iOS 尝试直达无线局域网，失败则回退应用设置页）。
/// 返回是否成功拉起系统设置界面。
Future<bool> openWifiSettings() async {
  try {
    final ok = await _channel.invokeMethod<bool>('openWifiSettings');
    return ok ?? false;
  } on MissingPluginException {
    return false;
  } on PlatformException {
    return false;
  } catch (_) {
    return false;
  }
}

/// 申请手机录像所需权限（Android 9 及以下申请存储权限；Android 10+ / iOS 写入应用专属目录无需权限）。
/// 返回是否已获得权限。
Future<bool> requestRecordPermission() async {
  try {
    final ok = await _channel.invokeMethod<bool>('requestRecordPermission');
    return ok ?? false;
  } on MissingPluginException {
    return false;
  } on PlatformException {
    return false;
  } catch (_) {
    return false;
  }
}
