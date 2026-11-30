import XCTest

final class OfferPreferencesTests: XCTestCase {
    func testDefaultsAndPlatformOverridesChangeTheSameOffer() throws {
        let engine = try XCTUnwrap(OfferEngine(bundle: Bundle(for: Self.self)))
        let doorDash = "DoorDash\n$12.00\n5 mi\n30 min\nAccept"
        let eats = "Uber Eats\n$12.00\n5 mi\n30 min\nAccept"
        var preferences = OfferPreferences()
        XCTAssertEqual(engine.parseRealCandidate(doorDash, preferences: preferences)?.verdict, "TAKE")

        preferences.overrides[.doorDash] = .init(minHourly: 25, minMile: 1.25, maxMiles: 15, maxMinutes: 60)
        XCTAssertEqual(engine.parseRealCandidate(doorDash, preferences: preferences)?.verdict, "MAYBE")
        XCTAssertEqual(engine.parseRealCandidate(eats, preferences: preferences)?.verdict, "TAKE")

        preferences.overrides[.doorDash] = OfferProfile.premium.criteria
        XCTAssertEqual(engine.parseRealCandidate(doorDash, preferences: preferences)?.verdict, "SKIP")
        preferences.overrides.removeValue(forKey: .doorDash)
        XCTAssertEqual(engine.parseRealCandidate(doorDash, preferences: preferences)?.verdict, "TAKE")

        preferences.disabled.insert(.doorDash)
        XCTAssertNil(engine.parseRealCandidate(doorDash, preferences: preferences))
        XCTAssertEqual(engine.parseRealCandidate(eats, preferences: preferences)?.verdict, "TAKE")
    }

    func testCostAndPickupActOnTheExistingCalculationEngine() throws {
        let engine = try XCTUnwrap(OfferEngine(bundle: Bundle(for: Self.self)))
        let offer = "UberX\n$12.00\n10 min (2 mi)\n20 min (3 mi)\nAccept"
        var preferences = OfferPreferences()
        preferences.base.includePickup = false
        preferences.base.costPerMile = 1
        let result = try XCTUnwrap(engine.parseRealCandidate(offer, preferences: preferences))
        XCTAssertEqual(result.total, 12, accuracy: 0.001)
        XCTAssertEqual(result.miles, 3, accuracy: 0.001)
        XCTAssertEqual(result.minutes, 20, accuracy: 0.001)
        XCTAssertEqual(result.hourly, 27, accuracy: 0.001)
        XCTAssertEqual(result.perMile, 3, accuracy: 0.001)
    }

    func testFreshInstallDefaultsAndPersistedSettingsMatchAcrossReaders() throws {
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: folder) }
        let file = folder.appendingPathComponent("offer-preferences.json")
        let app = OfferPreferenceStore(file: file)
        let capture = OfferPreferenceStore(file: file)
        XCTAssertEqual(try capture.load(), OfferPreferences())

        var preferences = OfferPreferences()
        preferences.base = OfferProfile.casual.criteria
        preferences.overrides[.uber] = OfferProfile.premium.criteria
        preferences.disabled.insert(.lyft)
        try app.save(preferences)
        XCTAssertEqual(try capture.load(), preferences)

        var invalid = preferences
        invalid.base.minHourly = .infinity
        XCTAssertThrowsError(try app.save(invalid))
        XCTAssertEqual(try capture.load(), preferences)
        try Data("bad payload".utf8).write(to: file)
        XCTAssertThrowsError(try capture.load())
    }
}
