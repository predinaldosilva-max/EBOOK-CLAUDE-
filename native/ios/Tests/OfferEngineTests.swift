import XCTest

final class OfferEngineTests: XCTestCase {
    func testFixturesReuseTheWebEngine() throws {
        let engine = try XCTUnwrap(OfferEngine(bundle: Bundle(for: Self.self)))
        let rows = [
            ("UberX\n$29.21\n12 min (4.9 mi)\n12 min (5.1 mi)", "Uber", 29.21),
            ("Lyft\n$24.03\n6 min (2 mi)\n16 min (7.3 mi)", "Lyft", 24.03),
            ("DoorDash\n$18.50 guaranteed\nTotal 4.2 mi\nTotal 21 min", "DoorDash", 18.50),
            ("Uber Eats\n$15.00\nTotal 4 mi\nTotal 24 min", "Uber Eats", 15.00),
            ("Instacart\n$37.00\nTotal 7 mi\nTotal 36 min", "Instacart", 37.00)
        ]
        for (text, platform, pay) in rows {
            let result = try XCTUnwrap(engine.parse("WORKKIT DEMO OFFER\n" + text))
            XCTAssertEqual(result.platform, platform)
            XCTAssertEqual(result.total, pay, accuracy: 0.001)
            XCTAssertEqual(result.hourly, pay * 60 / result.minutes, accuracy: 0.001)
            XCTAssertEqual(result.perMile, pay / result.miles, accuracy: 0.001)
        }
        XCTAssertNil(engine.parse(rows[0].0))
        XCTAssertNil(engine.parse("WORKKIT DEMO OFFER\nUberX\n$29.21"))
    }

    func testRoutesOnlySyntheticOffersToDistinctPresentationChannels() throws {
        let engine = try XCTUnwrap(OfferEngine(bundle: Bundle(for: Self.self)))
        let offer = "\nUberX\n$29.21\n12 min (4.9 mi)\n12 min (5.1 mi)"
        let live = PilotSignal.liveMarker + offer
        let banner = PilotSignal.bannerMarker + offer
        XCTAssertEqual(PilotSignal.read(from: live), .live)
        XCTAssertEqual(PilotSignal.read(from: banner), .banner)
        XCTAssertNil(PilotSignal.read(from: live + "\n" + banner))
        XCTAssertNil(PilotSignal.read(from: offer))
        XCTAssertEqual(engine.parse(PilotSignal.banner.parserInput(banner)), engine.parse(live))
    }

    func testRecognizesOfferLayoutsWithoutDemoMarker() throws {
        let engine = try XCTUnwrap(OfferEngine(bundle: Bundle(for: Self.self)))
        let rows = [
            ("UberX Exclusive\n$29.21\n12 min (4.9 mi)\n12 min (5.1 mi)\nAccept", "Uber", "TAKE"),
            ("Lyft\n$24.03 incluido un bono de $4\n6 min · 2 mi\n16 min · 7.3 mi\nAceptar", "Lyft", "TAKE"),
            ("DoorDash\n$11.00 guaranteed\nTotal 5 mi\nTotal 30 min\nAccept", "DoorDash", "MAYBE"),
            ("Uber Eats\n$5.00\n4 mi\n24 min\nAccept delivery", "Uber Eats", "SKIP"),
            ("Instacart\n$37.00\n7 mi\n36 min\n18 items\nAccept batch", "Instacart", "TAKE")
        ]
        for (text, platform, verdict) in rows {
            let result = try XCTUnwrap(engine.parseRealCandidate(text), platform)
            XCTAssertEqual(result.platform, platform)
            XCTAssertEqual(result.verdict, verdict)
            XCTAssertNil(engine.parse(text))
        }
    }

    func testRejectsInconclusiveScreensInFieldValidation() throws {
        let engine = try XCTUnwrap(OfferEngine(bundle: Bundle(for: Self.self)))
        let screens = [
            "DoorDash\n$18.50\n4 mi\n21 min\nOrder history",
            "DoorDash\n$18.50\n4 mi\n21 min\nHow to accept",
            "Uber Eats\n$18.50\n4 mi\nAccept delivery",
            "$18.50\n4 mi\n21 min\nAccept",
            "DoorDash\nUber Eats\n$18.50\n4 mi\n21 min\nAccept",
            "DoorDash\n$19.50\n$18.50\n4 mi\n21 min\nAccept",
            "WORKKIT DEMO OFFER\nDoorDash\n$18.50\n4 mi\n21 min\nAccept",
            "WORKKIT DEMO BANNER\nDoorDash\n$18.50\n4 mi\n21 min\nAccept"
        ]
        for text in screens {
            XCTAssertNil(engine.parseRealCandidate(text), text)
        }
    }

    func testRequiresTwoFramesAndClearsDuplicatesAfterTheOfferLeaves() {
        let offer = OfferResult(platform: "Uber", total: 25, miles: 5, minutes: 30,
                                hourly: 50, perMile: 5, verdict: "TAKE")
        var gate = OfferGate()
        XCTAssertNil(gate.observe(offer))
        XCTAssertEqual(gate.observe(offer), offer)
        XCTAssertNil(gate.observe(offer))
        for _ in 0..<3 { XCTAssertNil(gate.observe(nil)) }
        XCTAssertNil(gate.observe(offer))
        XCTAssertEqual(gate.observe(offer), offer)
    }
}
