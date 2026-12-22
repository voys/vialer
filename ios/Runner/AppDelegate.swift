import UIKit
import Flutter
import flutter_phone_lib
import Intents
import UserNotifications

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
    private let logger = Logger()
    private let flutterSharedPreferences = FlutterSharedPreferences()
    private var segment: Segment?
    private var nativeToFlutter: NativeToFlutter?
    private var middleware: Middleware?
    /// A call started before Flutter's engine was ready, e.g. from Contacts on a cold launch.
    private var pendingStartCallNumber: String?

    private var ringtonePath: String {
        let filename = "ringtone-\(Bundle.brandName)"

        if Bundle.main.path(forResource: filename, ofType: "wav") != nil {
            return "\(filename).wav"
        }
        
        return "ringtone.wav"
    }
    
    override func application(_ application: UIApplication, willFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey : Any]? = nil) -> Bool {
        addOnMissedCallNotificationPressedDelegate()

        return super.application(application, willFinishLaunchingWithOptions: launchOptions)
    }

    override func application(
        _ application: UIApplication,
        didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
    ) -> Bool {
        UIApplication.shared.registerForRemoteNotifications()

        UNUserNotificationCenter.current().delegate = self

        if segment == nil {
            segment = Segment(logger: self.logger, prefs: self.flutterSharedPreferences)
            segment?.initialize()
        }

        let middleware = Middleware(logger: self.logger, segment: self.segment!)
        self.middleware = middleware

        startPhoneLib(
            GeneratedPluginRegistrant.register,
            nativeMiddleware: middleware,
            onCallEnded: { (call) in
                self.segment?.track(event: "phone-lib-voip-call-ended", properties: [
                    "call_id" : middleware.currentCallInfo?.callId ?? "",
                    "correlation_id" : middleware.currentCallInfo?.correlationId ?? "",
                    "push_received_time" : middleware.currentCallInfo?.pushReceivedTime ?? "",
                    "reason" : call.reason,
                    "direction" : call.direction,
                    "duration" : call.duration,
                    "middleware_url" : middleware.baseUrl,
                ])

                middleware.currentCallInfo = nil
            },
            onLogReceived: { message, level in
                self.logger.writeLog(message)
            },
            ringtonePath: self.ringtonePath
        )

        return super.application(application, didFinishLaunchingWithOptions: launchOptions)
    }

    func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
        GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)

        guard let middleware = middleware else { return }

        let messenger = engineBridge.applicationRegistrar.messenger()
        ContactSortHostApiSetup.setUp(binaryMessenger: messenger, api: ContactSortApi())
        NativeLoggingSetup.setUp(binaryMessenger: messenger, api: logger)
        NativeMetricsSetup.setUp(binaryMessenger: messenger, api: Metrics())
        CallScreenBehaviorSetup.setUp(binaryMessenger: messenger, api: CallScreenBehaviorApi())
        TonesSetup.setUp(binaryMessenger: messenger, api: SystemTones())
        ContactsSetup.setUp(binaryMessenger: messenger, api: ContactImporter(logger: logger))
        MiddlewareRegistrarSetup.setUp(binaryMessenger: messenger, api: middleware)
        nativeToFlutter = NativeToFlutter(binaryMessenger: messenger)
        NativeClipboardSetup.setUp(binaryMessenger: messenger, api: NativeClipboardApi())
        NativeDeviceSetup.setUp(binaryMessenger: messenger, api: DeviceApi())

        if let number = pendingStartCallNumber {
            pendingStartCallNumber = nil
            nativeToFlutter?.launchDialerAndPopulateNumber(number: number, completion: { _ in })
        }
    }

    /// Handles receiving call starts from outside the application (e.g. contacts)
    func handleStartCall(_ userActivity: NSUserActivity) {
        guard let handle = userActivity.startCallHandle else { return }

        let number = formatPhoneNumber(handle)

        guard let nativeToFlutter = nativeToFlutter else {
            pendingStartCallNumber = number
            return
        }

        nativeToFlutter.launchDialerAndPopulateNumber(number: number, completion: { _ in })
    }
    
    override func application(_ application: UIApplication,
                didRegisterForRemoteNotificationsWithDeviceToken
                    deviceToken: Data) {
        flutterSharedPreferences.remoteNotificationToken = String(deviceToken: deviceToken)
    }

    override func application(_ application: UIApplication,
                didFailToRegisterForRemoteNotificationsWithError
                    error: Error) {
        logger.writeLog("Failed to register for remote notifications: \(error).")
    }
}

/// With the scene lifecycle, iOS delivers user activities to the scene delegate, never to the app
/// delegate: on a cold launch in the connection options, otherwise through `continue`.
class SceneDelegate: FlutterSceneDelegate {
    override func scene(
        _ scene: UIScene,
        willConnectTo session: UISceneSession,
        options connectionOptions: UIScene.ConnectionOptions
    ) {
        super.scene(scene, willConnectTo: session, options: connectionOptions)
        connectionOptions.userActivities.forEach {
            (UIApplication.shared.delegate as? AppDelegate)?.handleStartCall($0)
        }
    }

    override func scene(_ scene: UIScene, continue userActivity: NSUserActivity) {
        super.scene(scene, continue: userActivity)
        (UIApplication.shared.delegate as? AppDelegate)?.handleStartCall(userActivity)
    }
}

extension AppDelegate {
    private func formatPhoneNumber(_ number: String) -> String {
        return number.replacingOccurrences(of: "[^0-9\\+]", with: "", options: .regularExpression)
    }
}

protocol SupportedStartCallIntent {
    var contacts: [INPerson]? { get }
}

extension INStartAudioCallIntent: SupportedStartCallIntent {}

extension NSUserActivity {
    var startCallHandle: String? {
        guard let startCallIntent = interaction?.intent as? SupportedStartCallIntent else {
            return nil
        }
        return startCallIntent.contacts?.first?.personHandle?.value
    }
}

extension Bundle {
    internal static var brandName: String {
        return (Bundle.main.infoDictionary?["CFBundleDisplayName"] as? String ?? "").lowercased()
    }
}

extension String {
    fileprivate init(deviceToken: Data) {
        self = deviceToken.map { String(format: "%.2hhx", $0) }.joined()
    }
}

