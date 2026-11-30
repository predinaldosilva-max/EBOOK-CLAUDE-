import ActivityKit
import Foundation

struct OfferActivity: ActivityAttributes {
    struct ContentState: Codable, Hashable {
        enum Phase: String, Codable { case waiting, offer, control, ended }
        var phase: Phase
        var platform: String = ""
        var total: Double = 0
        var hourly: Double = 0
        var perMile: Double = 0
        var verdict: String = ""
        var expires: Date
    }

    var session: String
    var sessionExpires: Date
}
