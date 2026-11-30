import Foundation

enum OfferBadge: String, CaseIterable, Identifiable {
    case take = "TAKE"
    case maybe = "MAYBE"
    case skip = "SKIP"

    var id: Self { self }

    var marker: String {
        switch self {
        case .take: return "🟢"
        case .maybe: return "🟡"
        case .skip: return "🔴"
        }
    }

    var meaning: String {
        switch self {
        case .take: return "Atende aos seus critérios"
        case .maybe: return "Perto do seu mínimo"
        case .skip: return "Fora dos seus critérios"
        }
    }
}
