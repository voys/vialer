import Foundation
import Segment

class Segment {

    private var isIdentified = false
    private var analytics: Analytics?

    private let logger: Logger
    private let prefs: FlutterSharedPreferences

    init(logger: Logger, prefs: FlutterSharedPreferences) {
        self.logger = logger
        self.prefs = prefs
    }

    func initialize() {
        if analytics != nil {
            return
        }
        
        if Segment.key?.isEmpty != false {
            logger.writeLog("Unable to initialize metrics, there is no key.")
            isIdentified = false
            return
        }

        // On by default, this reports the usage of the SDK itself to Segment.
        Telemetry.shared.enable = false

        let configuration = Configuration(writeKey: Segment.key!)
            .setTrackedApplicationLifecycleEvents(.none)
            .flushAt(1)
        let analytics = Analytics(configuration: configuration)
        analytics.add(plugin: AnonymizeContext())
        self.analytics = analytics
    }

    func track(event: String, properties: [String : Any]) {
        let regex = try! NSRegularExpression(pattern: "[a-z]+(-[a-z]+)*")
        assert(regex.firstMatch(in: event, range: NSRange(location: 0, length: event.count)) != nil, "Event name not in param-casing.")

        initialize()

        guard let analytics = analytics else {
            logger.writeLog("Segment not initialized, logging event: \(event) with properties: \(properties)")
            return
        }
        
        logger.writeLog("Native Segment Event: \(event) with properties: \(properties)")
        
        self.identifyIfNecessary(analytics) {
            analytics.track(name: event, properties: properties)
        }
    }

    private func identifyIfNecessary(_ analytics: Analytics, _ callback: @escaping () -> Void) {
        if isIdentified {
            callback()
            return
        }

        guard let user = prefs.systemUser else {
            logger.writeLog("Unable to identify user for native metrics.")
            return
        }

        guard let userUuid = user["uuid"] as? String else {
            logger.writeLog("Unable to find user uuid for native metrics.")
            return
        }

        analytics.identify(userId: userUuid)
        isIdentified = true

        DispatchQueue.main.asyncAfter(deadline: .now() + 5) {
            callback()
        }
    }

    private static let key = Bundle.main.infoDictionary?["Segment Key"] as? String
}

/// Leaves out what could identify the device from every event.
private class AnonymizeContext: Plugin {
    let type = PluginType.enrichment
    weak var analytics: Analytics?

    func execute<T: RawEvent>(event: T?) -> T? {
        guard var event = event else { return nil }

        var context = event.context?.dictionaryValue ?? [:]
        var device = context["device"] as? [String: Any] ?? [:]
        device["id"] = ""
        device["advertisingId"] = ""
        device["token"] = ""
        context["device"] = device
        context["ip"] = "0.0.0.0"

        // Rather no event than one with the original context.
        guard let anonymized = try? JSON(context) else { return nil }
        event.context = anonymized
        return event
    }
}
