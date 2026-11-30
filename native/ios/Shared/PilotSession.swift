import Foundation

struct PilotSession: Codable {
    let id: String
    let activityID: String
    let expires: Date

    static var storage: URL? {
        guard let group = Bundle.main.object(forInfoDictionaryKey: "WorkKitAppGroup") as? String
        else { return nil }
        // AltStore adjusts the App Group to the tester's signing team.
        let provisioned = Bundle.main.object(forInfoDictionaryKey: "ALTAppGroups") as? [String] ?? []
        let groupID = provisioned.first { $0 == group || $0.hasPrefix(group + ".") } ?? group
        return FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: groupID)
    }

    private static let file = "pilot-session.json"
    private static let statusFile = "pilot-status.txt"

    static func load() -> PilotSession? {
        guard let url = storage?.appendingPathComponent(file),
              let data = try? Data(contentsOf: url),
              let result = try? JSONDecoder().decode(Self.self, from: data),
              result.expires > Date()
        else { return nil }
        return result
    }

    static func save(_ session: Self) throws {
        guard let storage else {
            throw NSError(domain: "WorkKitPilot", code: 1,
                userInfo: [NSLocalizedDescriptionKey: "App Group indisponível."])
        }
        try JSONEncoder().encode(session).write(to: storage.appendingPathComponent(file), options: .atomic)
    }

    static func clear() {
        guard let url = storage?.appendingPathComponent(file) else { return }
        try? FileManager.default.removeItem(at: url)
    }

    static func status(_ message: String) {
        guard let url = storage?.appendingPathComponent(statusFile) else { return }
        try? Data(message.utf8).write(to: url, options: .atomic)
    }

    static func status() -> String {
        guard let url = storage?.appendingPathComponent(statusFile) else { return "App Group indisponível." }
        return (try? String(contentsOf: url, encoding: .utf8)) ?? "Sem sessão."
    }
}
