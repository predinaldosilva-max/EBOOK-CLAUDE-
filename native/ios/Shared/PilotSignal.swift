import Foundation

enum PilotSignal: Equatable {
    static let liveMarker = "WORKKIT DEMO OFFER"
    static let bannerMarker = "WORKKIT DEMO BANNER"

    case live
    case banner

    static func read(from text: String) -> Self? {
        let live = text.localizedCaseInsensitiveContains(liveMarker)
        let banner = text.localizedCaseInsensitiveContains(bannerMarker)
        guard live != banner else { return nil }
        return live ? .live : .banner
    }

    func parserInput(_ text: String) -> String {
        switch self {
        case .live: return text
        case .banner: return text.replacingOccurrences(of: Self.bannerMarker, with: Self.liveMarker,
                                                       options: [.caseInsensitive])
        }
    }
}
