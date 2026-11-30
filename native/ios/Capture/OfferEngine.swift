import Foundation
import JavaScriptCore

struct OfferResult: Equatable {
    let platform: String
    let total: Double
    let miles: Double
    let minutes: Double
    let hourly: Double
    let perMile: Double
    let verdict: String
}

final class OfferEngine {
    private let context: JSContext
    private let api: JSValue

    init?(bundle: Bundle) {
        guard let context = JSContext() else { return nil }
        for name in ["earnings", "trip-assistant"] {
            guard let url = bundle.url(forResource: name, withExtension: "js"),
                  let source = try? String(contentsOf: url, encoding: .utf8)
            else { return nil }
            context.evaluateScript(source)
            if context.exception != nil { return nil }
        }
        guard let api = context.objectForKeyedSubscript("TripAssistant"), !api.isUndefined else { return nil }
        self.context = context
        self.api = api
    }

    func parse(_ text: String) -> OfferResult? {
        guard text.localizedCaseInsensitiveContains("WORKKIT DEMO OFFER") else { return nil }
        return analyze(text, preferences: OfferPreferences())
    }

    func parseRealCandidate(_ text: String, preferences: OfferPreferences = OfferPreferences()) -> OfferResult? {
        guard PilotSignal.read(from: text) == nil,
              !text.localizedCaseInsensitiveContains("WORKKIT DEMO"),
              text.split(whereSeparator: \.isNewline).contains(where: { line in
                  Self.offerActions.contains(String(line).trimmingCharacters(in: .whitespaces).lowercased())
              })
        else { return nil }
        return analyze(text, preferences: preferences)
    }

    // An explicit offer action and an unambiguous platform, fare and route
    // are required. The offer text cannot identify the foreground app itself.
    private static let offerActions: Set<String> = [
        "accept", "accept offer", "accept batch", "accept delivery", "accept ride",
        "aceptar", "aceptar oferta", "aceitar", "aceitar oferta", "match", "match request"
    ]

    private func analyze(_ text: String, preferences: OfferPreferences) -> OfferResult? {
        context.exception = nil
        guard let parsed = api.invokeMethod("parse", withArguments: [String(text.prefix(6000))]),
              let label = parsed.forProperty("platform")?.toString(),
              let recognizedPlatform = OfferPlatform(rawValue: label),
              !preferences.disabled.contains(recognizedPlatform),
              let analysis = api.invokeMethod("analyze", withArguments: [
                  parsed, preferences.criteria(for: recognizedPlatform).engineValues, true
              ]),
              context.exception == nil,
              let values = analysis.toDictionary(),
              let platform = values["platform"] as? String, !platform.isEmpty,
              let total = values["total"] as? Double, total > 0,
              let miles = values["miles"] as? Double, miles > 0,
              let minutes = values["minutes"] as? Double, minutes > 0,
              let hourly = values["hourly"] as? Double, hourly.isFinite,
              let perMile = values["perMile"] as? Double, perMile.isFinite,
              let verdict = values["status"] as? String
        else { return nil }
        return OfferResult(platform: platform, total: total, miles: miles, minutes: minutes,
                           hourly: hourly, perMile: perMile, verdict: verdict)
    }
}

struct OfferGate {
    private var candidate: OfferResult?
    private var published: OfferResult?
    private var misses = 0

    mutating func observe(_ result: OfferResult?) -> OfferResult? {
        guard let result else {
            candidate = nil
            misses += 1
            if misses >= 3 { published = nil }
            return nil
        }
        misses = 0
        defer { candidate = result }
        guard candidate == result, published != result else { return nil }
        published = result
        return result
    }
}
