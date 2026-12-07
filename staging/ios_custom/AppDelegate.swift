import Flutter
import UIKit
import WidgetKit

@main
@objc class AppDelegate: FlutterAppDelegate {
  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    GeneratedPluginRegistrant.register(with: self)

    // Мост Flutter ↔ виджеты (WidgetKit)
    if let controller = window?.rootViewController as? FlutterViewController {
      let channel = FlutterMethodChannel(
        name: "ru.nhtk.schedule/widget",
        binaryMessenger: controller.binaryMessenger
      )
      channel.setMethodCallHandler { (call, result) in
        switch call.method {
        case "updateSnapshot":
          guard let args = call.arguments as? [String: Any],
                let json = args["json"] as? String else {
            result(FlutterError(code: "BAD_ARGS", message: "json expected", details: nil))
            return
          }
          if let container = FileManager.default.containerURL(
            forSecurityApplicationGroupIdentifier: "group.ru.nhtk.schedule.shared"
          ) {
            let url = container.appendingPathComponent("widget_snapshot.json")
            do {
              try json.data(using: .utf8)?.write(to: url)
              WidgetCenter.shared.reloadAllTimelines()
              result(nil)
            } catch {
              result(FlutterError(code: "WRITE_FAILED", message: error.localizedDescription, details: nil))
            }
          } else {
            result(FlutterError(code: "NO_APP_GROUP",
                                message: "App Group group.ru.nhtk.schedule.shared не настроена",
                                details: nil))
          }
        case "refresh":
          WidgetCenter.shared.reloadAllTimelines()
          result(nil)
        default:
          result(FlutterMethodNotImplemented)
        }
      }
    }

    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }
}
