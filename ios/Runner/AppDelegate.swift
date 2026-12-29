import UIKit
import Flutter
import GoogleMaps
import workmanager_apple

@UIApplicationMain

@objc class AppDelegate: FlutterAppDelegate {

    static let appGroup = "group.cl.mistatas.amaia"
    private static let sharedKeys = ["flutter.phone", "flutter.URL_PUSH_STATUS"]

    private static var mapsReady = false

    private var mkButtonChannel: MkButtoniOSChannel?

    override func application(
        _ application: UIApplication,
        didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?) -> Bool {

        let relaunchedForBluetooth = launchOptions?[.bluetoothCentrals] != nil
        MkButtoniOSService.shared.configureStateRestoration(relaunchedForBluetooth: relaunchedForBluetooth)

        GeneratedPluginRegistrant.register(with: self)
        UNUserNotificationCenter.current().delegate = self
        AppDelegate.syncSharedConfig()

        if let controller = window?.rootViewController as? FlutterViewController {
            let flutterChannel = FlutterMethodChannel(
                name: MkButtoniOSChannel.channelName,
                binaryMessenger: controller.binaryMessenger
            )
            mkButtonChannel = MkButtoniOSChannel(channel: flutterChannel)
            flutterChannel.setMethodCallHandler { [weak self] call, result in
                self?.mkButtonChannel?.handle(call, result: result)
            }

            let sharedChannel = FlutterMethodChannel(
                name: "com.mistatas.amaia.shared",
                binaryMessenger: controller.binaryMessenger
            )
            sharedChannel.setMethodCallHandler { call, result in
                if call.method == "setMapsKey" {
                    result(AppDelegate.setMapsKey(call.arguments as? String))
                    return
                }
                guard call.method == "syncSharedConfig" else {
                    result(FlutterMethodNotImplemented)
                    return
                }
                AppDelegate.syncSharedConfig()
                result(nil)
            }
        }

        WorkmanagerPlugin.setPluginRegistrantCallback { registry in
            GeneratedPluginRegistrant.register(with: registry)
        }

        WorkmanagerPlugin.registerPeriodicTask(
            withIdentifier: "com.amaia.alive.task.periodic",
            frequency: NSNumber(value: 240 * 60)
        )

        return super.application(application, didFinishLaunchingWithOptions: launchOptions)
    }

    static func setMapsKey(_ key: String?) -> Bool {
        if mapsReady { return true }
        guard let key = key, !key.isEmpty else { return false }
        mapsReady = GMSServices.provideAPIKey(key)
        return mapsReady
    }

    static func syncSharedConfig() {
        guard let shared = UserDefaults(suiteName: appGroup) else { return }
        let standard = UserDefaults.standard
        for key in sharedKeys {
            if let value = standard.string(forKey: key) {
                shared.set(value, forKey: key)
            } else {
                shared.removeObject(forKey: key)
            }
        }
    }

    override func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        willPresent notification: UNNotification,
        withCompletionHandler completionHandler: @escaping (UNNotificationPresentationOptions) -> Void) {
        if notification.request.trigger is UNPushNotificationTrigger {
            super.userNotificationCenter(center, willPresent: notification, withCompletionHandler: completionHandler)
            return
        }
        completionHandler([.alert, .sound])
    }
}