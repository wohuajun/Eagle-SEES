import Flutter
import UIKit

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
  private var systemChannel: FlutterMethodChannel?

  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)

    let channel = FlutterMethodChannel(
      name: "edvia/system",
      binaryMessenger: engineBridge.applicationRegistrar.messenger()
    )
    channel.setMethodCallHandler { [weak self] call, result in
      switch call.method {
      case "openWifiSettings":
        self?.openWifiSettings(result: result) ?? result(false)
      case "requestRecordPermission":
        // 录像保存在应用 Documents/recordings 目录（可通过“文件”App 访问），无需额外系统权限。
        result(true)
      default:
        result(FlutterMethodNotImplemented)
      }
    }
    systemChannel = channel
  }

  /// Opens the system Wi-Fi settings. Prefers jumping straight to the WLAN list
  /// via private App-Prefs schemes; falls back to this app's settings page.
  private func openWifiSettings(result: @escaping FlutterResult) {
    let directURLs = [
      "App-Prefs:root=WLAN",
      "App-Prefs:root=WiFi",
      "App-Prefs:root=WIFI",
    ].compactMap { URL(string: $0) }
    let fallback = URL(string: UIApplication.openSettingsURLString)
    open(urls: directURLs, fallback: fallback, result: result)
  }

  private func open(urls: [URL], fallback: URL?, result: @escaping FlutterResult) {
    guard let next = urls.first else {
      guard let fallback = fallback else {
        result(false)
        return
      }
      UIApplication.shared.open(fallback, options: [:]) { opened in
        result(opened)
      }
      return
    }
    UIApplication.shared.open(next, options: [:]) { [weak self] opened in
      if opened {
        result(true)
      } else {
        self?.open(urls: Array(urls.dropFirst()), fallback: fallback, result: result)
      }
    }
  }
}
