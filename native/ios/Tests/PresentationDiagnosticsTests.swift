import UIKit
import UserNotifications
import Vision
import XCTest

final class PresentationDiagnosticsTests: XCTestCase {
    private struct Seeded: RandomNumberGenerator {
        var value: UInt64 = 408_317
        mutating func next() -> UInt64 {
            value = value &* 6364136223846793005 &+ 1442695040888963407
            return value
        }
    }

    @MainActor
    func testUnseenImagesGoThroughVisionAndWebEngineInSequence() throws {
        let engine = try XCTUnwrap(OfferEngine(bundle: Bundle(for: Self.self)))
        var rng = Seeded()
        let offers = LabOffer.generate(using: &rng)
        XCTAssertEqual(Set(offers.map(\.cents)).count, 6)
        var gate = OfferGate()
        var processing: [Int] = []
        for (index, offer) in offers.enumerated() {
            let start = ProcessInfo.processInfo.systemUptime
            let format = UIGraphicsImageRendererFormat()
            format.scale = 1
            let image = UIGraphicsImageRenderer(size: CGSize(width: 720, height: 440), format: format).image {
                $0.cgContext.setFillColor(UIColor.white.cgColor)
                $0.cgContext.fill(CGRect(x: 0, y: 0, width: 720, height: 440))
                for (row, text) in ([PilotSignal.bannerMarker] + offer.lines).enumerated() {
                    (text as NSString).draw(at: CGPoint(x: 35, y: 34 + row * 64),
                        withAttributes: [.font: UIFont.systemFont(ofSize: 34, weight: .bold),
                                         .foregroundColor: UIColor.black])
                }
            }
            let input = VNImageRequestHandler(cgImage: try XCTUnwrap(image.cgImage))
            let text = try CaptureOCR.read(input)
            let channel = try XCTUnwrap(PilotSignal.read(from: text))
            XCTAssertEqual(channel, .banner)
            let result = try XCTUnwrap(engine.parse(channel.parserInput(text)), text)
            processing.append(Int((ProcessInfo.processInfo.systemUptime - start) * 1000))
            XCTAssertEqual(result.platform, "DoorDash")
            XCTAssertEqual(result.total, Double(offer.cents) / 100, accuracy: 0.001)
            XCTAssertEqual(result.miles, Double(offer.mileTenths) / 10, accuracy: 0.001)
            XCTAssertEqual(result.minutes, Double(offer.minutes), accuracy: 0.001)
            XCTAssertEqual(result.hourly, result.total * 60 / result.minutes, accuracy: 0.001)
            XCTAssertEqual(result.perMile, result.total / result.miles, accuracy: 0.001)
            XCTAssertEqual(result.verdict, index.isMultiple(of: 2) ? "TAKE" : "SKIP")
            XCTAssertNil(gate.observe(result))
            XCTAssertEqual(gate.observe(result), result)
            XCTAssertNil(gate.observe(result))
        }
        print("Vision + análise em simulador (ms): \(processing)")
    }

    @MainActor
    func testRecognizesMarkerlessOfferFromPixels() throws {
        let engine = try XCTUnwrap(OfferEngine(bundle: Bundle(for: Self.self)))
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        let lines = ["DoorDash", "$11.00 guaranteed", "Total 5 mi", "Total 30 min", "Accept"]
        let image = UIGraphicsImageRenderer(size: CGSize(width: 720, height: 440), format: format).image {
            $0.cgContext.setFillColor(UIColor.white.cgColor)
            $0.cgContext.fill(CGRect(x: 0, y: 0, width: 720, height: 440))
            for (row, line) in lines.enumerated() {
                (line as NSString).draw(at: CGPoint(x: 35, y: 34 + row * 64),
                    withAttributes: [.font: UIFont.systemFont(ofSize: 34, weight: .bold),
                                     .foregroundColor: UIColor.black])
            }
        }
        let text = try CaptureOCR.read(VNImageRequestHandler(cgImage: try XCTUnwrap(image.cgImage)))
        XCTAssertNil(PilotSignal.read(from: text))
        let offer = try XCTUnwrap(engine.parseRealCandidate(text))
        XCTAssertEqual(offer.platform, "DoorDash")
        XCTAssertEqual(offer.hourly, 22, accuracy: 0.001)
        XCTAssertEqual(offer.perMile, 2.2, accuracy: 0.001)
        XCTAssertEqual(offer.verdict, "MAYBE")
    }

    func testNotificationRequestsAreActiveDistinctAndRetainTrace() {
        let first = PresentationProbe.request(id: "workkit.lab.offer.1", title: "Lab", body: "Oferta",
                                               values: ["trace": "A"])
        let second = PresentationProbe.request(id: "workkit.lab.offer.2", title: "Lab", body: "Oferta",
                                                values: ["trace": "B"])
        let control = PresentationProbe.request(id: "workkit.lab.control.1", title: "Lab", body: "Controle",
            values: [:], trigger: UNTimeIntervalNotificationTrigger(timeInterval: 5, repeats: false))
        XCTAssertNotEqual(first.identifier, second.identifier)
        XCTAssertEqual(first.content.interruptionLevel, .active)
        XCTAssertEqual(first.content.userInfo["trace"] as? String, "A")
        XCTAssertEqual(second.content.userInfo["trace"] as? String, "B")
        XCTAssertNil(first.trigger)
        XCTAssertEqual((control.trigger as? UNTimeIntervalNotificationTrigger)?.timeInterval, 5)
    }

    func testCardExpirationIsBoundedByOfferAndSession() {
        let now = Date(timeIntervalSince1970: 100)
        XCTAssertEqual(PresentationProbe.deadline(requestedAt: now,
            sessionExpires: now.addingTimeInterval(600)), now.addingTimeInterval(12))
        XCTAssertEqual(PresentationProbe.deadline(requestedAt: now,
            sessionExpires: now.addingTimeInterval(3)), now.addingTimeInterval(3))
    }
}
