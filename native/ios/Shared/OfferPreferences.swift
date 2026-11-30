import Foundation

enum OfferPlatform: String, CaseIterable, Identifiable, Codable {
    case uber = "Uber"
    case lyft = "Lyft"
    case doorDash = "DoorDash"
    case uberEats = "Uber Eats"
    case instacart = "Instacart"

    var id: Self { self }
}

enum OfferProfile: String, CaseIterable, Identifiable {
    case casual = "Casual"
    case standard = "Standard"
    case premium = "Premium"

    var id: Self { self }

    var criteria: OfferCriteria {
        switch self {
        case .casual: return .init(minHourly: 18, minMile: 1, maxMiles: 20, maxMinutes: 75)
        case .standard: return .init(minHourly: 23, minMile: 1.25, maxMiles: 15, maxMinutes: 60)
        case .premium: return .init(minHourly: 30, minMile: 1.75, maxMiles: 12, maxMinutes: 45)
        }
    }
}

struct OfferCriteria: Codable, Equatable {
    var minHourly: Double
    var minMile: Double
    var maxMiles: Double
    var maxMinutes: Double
    var costPerMile: Double = 0
    var includePickup: Bool = true

    var valid: Bool {
        (0.01...1000).contains(minHourly) && (0.01...100).contains(minMile) &&
        (0.01...3000).contains(maxMiles) && (0.01...1440).contains(maxMinutes) &&
        (0...100).contains(costPerMile)
    }

    var engineValues: [String: Any] {
        ["minHourly": minHourly, "minMile": minMile, "maxMiles": maxMiles,
         "maxMinutes": maxMinutes, "costPerMile": costPerMile, "includePickup": includePickup]
    }
}

struct OfferPreferences: Codable, Equatable {
    var base = OfferProfile.standard.criteria
    var overrides: [OfferPlatform: OfferCriteria] = [:]
    var disabled: Set<OfferPlatform> = []

    func criteria(for platform: OfferPlatform) -> OfferCriteria {
        overrides[platform] ?? base
    }

    var valid: Bool { base.valid && overrides.values.allSatisfy(\.valid) }
}

struct OfferPreferenceStore {
    let file: URL

    static func shared(in bundle: Bundle = .main) -> Self? {
        guard let group = bundle.object(forInfoDictionaryKey: "WorkKitSettingsGroup") as? String,
              let directory = FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: group)
        else { return nil }
        return Self(file: directory.appendingPathComponent("offer-preferences.json"))
    }

    func load() throws -> OfferPreferences {
        let data: Data
        do {
            data = try Data(contentsOf: file)
        } catch let error as CocoaError where error.code == .fileReadNoSuchFile {
            return OfferPreferences()
        }
        let preferences = try JSONDecoder().decode(OfferPreferences.self, from: data)
        guard preferences.valid else { throw StoreError.invalid }
        return preferences
    }

    func save(_ preferences: OfferPreferences) throws {
        guard preferences.valid else { throw StoreError.invalid }
        try JSONEncoder().encode(preferences).write(to: file, options: .atomic)
    }

    private enum StoreError: Error { case invalid }
}
