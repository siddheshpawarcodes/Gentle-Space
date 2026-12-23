import Flutter
import LocalAuthentication
import UIKit

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)

    let channel = FlutterMethodChannel(
      name: "gentle/privacy", binaryMessenger: engineBridge.applicationRegistrar.messenger())
    channel.setMethodCallHandler { call, result in
      switch call.method {
      case "onDeviceSpeech":
        // The speech plugin sets requiresOnDeviceRecognition and fails rather than going online.
        result(true)
      case "excludeFromBackup":
        guard let path = call.arguments as? String else {
          result(FlutterError(code: "args", message: "path missing", details: nil))
          return
        }
        var url = URL(fileURLWithPath: path, isDirectory: true)
        var values = URLResourceValues()
        values.isExcludedFromBackup = true
        do {
          try url.setResourceValues(values)
          result(nil)
        } catch {
          result(FlutterError(code: "backup", message: error.localizedDescription, details: nil))
        }
      case "keepAwake":
        UIApplication.shared.isIdleTimerDisabled = call.arguments as? Bool ?? false
        result(nil)
      case "dial":
        guard let number = call.arguments as? String, let url = URL(string: "tel:\(number)") else {
          result(nil)
          return
        }
        UIApplication.shared.open(url) { _ in result(nil) }
      case "share":
        let window = UIApplication.shared.connectedScenes.compactMap { ($0 as? UIWindowScene)?.keyWindow }.first
        if let root = window?.rootViewController, let text = call.arguments as? String {
          let sheet = UIActivityViewController(activityItems: [text], applicationActivities: nil)
          sheet.popoverPresentationController?.sourceView = root.view  // iPad needs an anchor
          sheet.popoverPresentationController?.sourceRect = CGRect(
            x: root.view.bounds.midX, y: root.view.bounds.midY, width: 0, height: 0)
          root.present(sheet, animated: true)
        }
        result(nil)
      case "canLock":
        result(LAContext().canEvaluatePolicy(.deviceOwnerAuthentication, error: nil))
      case "unlock":
        LAContext().evaluatePolicy(.deviceOwnerAuthentication, localizedReason: "Unlock Gentle Space") { ok, _ in
          DispatchQueue.main.async { result(ok) }
        }
      default:
        result(FlutterMethodNotImplemented)
      }
    }
  }
}
