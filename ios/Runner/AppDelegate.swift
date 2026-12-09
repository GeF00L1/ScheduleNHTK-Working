import Flutter
import UIKit
import UserNotifications
import WidgetKit
import workmanager_apple

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {

  private static let appGroupId = "group.ru.nhtk.schedule.shared"
  private static let snapshotFileName = "widget_snapshot.json"

  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    WorkmanagerPlugin.registerLaunchHandlers()

    UNUserNotificationCenter.current().delegate = self

    WorkmanagerPlugin.setPluginRegistrantCallback { registry in
      GeneratedPluginRegistrant.register(with: registry)
    }

    WorkmanagerPlugin.registerPeriodicTask(
      withIdentifier: "ru.nhtk.nhtkSchedule.nhtkPeriodicSync",
      frequency: NSNumber(value: 30 * 60)
    )
    WorkmanagerPlugin.registerPeriodicTask(
      withIdentifier: "nhtkPeriodicSync",
      frequency: NSNumber(value: 30 * 60)
    )

    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)

    let messenger = engineBridge.applicationRegistrar.messenger()

    // 1. Мост Flutter ↔ виджеты iOS (WidgetKit)
    let widgetChannel = FlutterMethodChannel(
      name: "ru.nhtk.schedule/widget",
      binaryMessenger: messenger
    )
    widgetChannel.setMethodCallHandler { call, result in
      switch call.method {
      case "updateSnapshot":
        guard let args = call.arguments as? [String: Any],
              let json = args["json"] as? String,
              let data = json.data(using: .utf8) else {
          result(FlutterError(code: "BAD_ARGS", message: "json expected", details: nil))
          return
        }

        // Записываем снапшот в контейнер App Group (для WidgetKit),
        // а если приложение установлено без App Group — сохраняем локальную копию без ошибки.
        if let container = FileManager.default.containerURL(
          forSecurityApplicationGroupIdentifier: Self.appGroupId
        ) {
          let url = container.appendingPathComponent(Self.snapshotFileName)
          try? data.write(to: url, options: .atomic)
        }
        if let supportDir = FileManager.default.urls(
          for: .applicationSupportDirectory,
          in: .userDomainMask
        ).first {
          try? FileManager.default.createDirectory(
            at: supportDir,
            withIntermediateDirectories: true
          )
          let fallbackUrl = supportDir.appendingPathComponent(Self.snapshotFileName)
          try? data.write(to: fallbackUrl, options: .atomic)
        }

        if #available(iOS 14.0, *) {
          WidgetCenter.shared.reloadAllTimelines()
        }
        result(nil)

      case "refresh":
        if #available(iOS 14.0, *) {
          WidgetCenter.shared.reloadAllTimelines()
        }
        result(nil)

      default:
        result(FlutterMethodNotImplemented)
      }
    }

    // 2. Мост версии приложения для проверки обновлений на iOS
    let updaterChannel = FlutterMethodChannel(
      name: "ru.nhtk.schedule/updater",
      binaryMessenger: messenger
    )
    updaterChannel.setMethodCallHandler { call, result in
      switch call.method {
      case "getAppVersion":
        let info = Bundle.main.infoDictionary
        let shortVersion = (info?["CFBundleShortVersionString"] as? String) ?? ""
        let buildStr = (info?["CFBundleVersion"] as? String) ?? "0"
        let buildCode = Int(buildStr) ?? 0
        result([
          "versionName": shortVersion,
          "versionCode": buildCode
        ])
      case "canInstallPackages":
        result(false)
      default:
        result(FlutterMethodNotImplemented)
      }
    }
  }

  override func userNotificationCenter(
    _ center: UNUserNotificationCenter,
    willPresent notification: UNNotification,
    withCompletionHandler completionHandler: @escaping (UNNotificationPresentationOptions) -> Void
  ) {
    if #available(iOS 14.0, *) {
      completionHandler([.banner, .list, .sound])
    } else {
      completionHandler([.alert, .sound])
    }
  }
}
