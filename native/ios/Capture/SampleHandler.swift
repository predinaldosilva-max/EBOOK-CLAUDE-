import ActivityKit
import CoreMedia
import Foundation
import OSLog
import ReplayKit
import UserNotifications
import Vision

final class SampleHandler: RPBroadcastSampleHandler {
    private let engine = OfferEngine(bundle: .main)
    private let logger = Logger(subsystem: "com.usaworkkit.pilot", category: "Capture")
    private var liveGate = OfferGate()
    private var bannerGate = OfferGate()
    private var lastScan = TimeInterval.zero
    private var deadline = TimeInterval.zero
    private var startedAt = Date()
    private var activityID: String?
    private var paused = false
    private var stopped = false
    private static let notificationID = "workkit.lab.synthetic-offer"

    override func broadcastStarted(withSetupInfo setupInfo: [String: NSObject]?) {
        guard engine != nil else {
            stop("Motor de análise indisponível.")
            return
        }
        startedAt = Date()
        deadline = ProcessInfo.processInfo.systemUptime + 600
        activityID = authorizedActivity()?.id
        logger.info("Captura iniciada pelo seletor do iOS.")
    }

    override func broadcastPaused() {
        paused = true
        liveGate = OfferGate()
        bannerGate = OfferGate()
        clearBanner()
    }

    override func broadcastResumed() { paused = false }

    override func broadcastFinished() {
        stopped = true
        clearBanner()
        if let activityID,
           let activity = Activity<OfferActivity>.activities.first(where: { $0.id == activityID }) {
            Task { await activity.end(nil, dismissalPolicy: .immediate) }
        }
    }

    override func processSampleBuffer(_ sampleBuffer: CMSampleBuffer, with sampleBufferType: RPSampleBufferType) {
        guard sampleBufferType == .video, !paused, !stopped else { return }
        let now = ProcessInfo.processInfo.systemUptime
        guard now < deadline else {
            stop("Tempo de captura do piloto encerrado.")
            return
        }
        guard now - lastScan >= 0.75 else { return }
        lastScan = now
        guard let buffer = CMSampleBufferGetImageBuffer(sampleBuffer),
              CVPixelBufferGetHeight(buffer) >= CVPixelBufferGetWidth(buffer)
        else { return }

        let request = VNRecognizeTextRequest()
        request.recognitionLevel = .fast
        request.recognitionLanguages = ["en-US"]
        request.usesLanguageCorrection = false
        request.minimumTextHeight = 0.013
        do {
            try VNImageRequestHandler(cvPixelBuffer: buffer, orientation: .up).perform([request])
            let lines = (request.results ?? [])
                .sorted { $0.boundingBox.midY > $1.boundingBox.midY }
                .compactMap { $0.topCandidates(1).first?.string }
            observe(lines.joined(separator: "\n"))
        } catch {
            observe("")
            logger.error("Vision não conseguiu ler o quadro.")
        }
    }

    private func observe(_ text: String) {
        let signal = PilotSignal.read(from: text)
        let result = signal.flatMap { engine?.parse($0.parserInput(text)) }

        if let offer = liveGate.observe(signal == .live ? result : nil) {
            publish(offer)
        }
        if let offer = bannerGate.observe(signal == .banner ? result : nil) {
            notify(offer, fallback: false)
        }
    }

    private func authorizedActivity() -> Activity<OfferActivity>? {
        // A different process may not see any ActivityKit handles. Avoid
        // starting one from the extension or assuming the update is visible.
        Activity<OfferActivity>.activities.first {
            $0.attributes.sessionExpires > Date() &&
            $0.attributes.sessionExpires >= startedAt &&
            $0.attributes.sessionExpires <= startedAt.addingTimeInterval(600)
        }
    }

    private func publish(_ offer: OfferResult) {
        guard let activity = authorizedActivity() else {
            logger.info("Oferta detectada. Nenhuma Atividade ao Vivo visível à extensão.")
            notify(offer, fallback: true)
            return
        }
        activityID = activity.id
        let expires = Date().addingTimeInterval(12)
        let state = OfferActivity.ContentState(phase: .offer, platform: offer.platform,
            total: offer.total, hourly: offer.hourly, perMile: offer.perMile,
            verdict: offer.verdict, expires: expires)
        let content = ActivityContent(state: state, staleDate: expires, relevanceScore: 100)
        Task {
            await activity.update(content, alertConfiguration: AlertConfiguration(
                title: "USA Work Kit", body: "Oferta fictícia analisada", sound: .default))
        }
        logger.info("Atualização solicitada ao ActivityKit.")
    }

    private func notify(_ offer: OfferResult, fallback: Bool) {
        let content = UNMutableNotificationContent()
        content.title = "Work Kit Lab · " + offer.platform
        let currency = FloatingPointFormatStyle<Double>.Currency(code: "USD", locale: Locale(identifier: "en_US"))
        let result = "\(offer.total.formatted(currency)) · \(offer.hourly.formatted(currency))/h · \(offer.perMile.formatted(currency))/mi · \(offer.verdict)"
        content.body = result + (fallback ? " • fallback" : " • teste de banner")
        UNUserNotificationCenter.current().add(
            UNNotificationRequest(identifier: Self.notificationID, content: content, trigger: nil)
        ) { [logger] error in
            if let error {
                logger.error("Falha no banner local: \(error.localizedDescription, privacy: .public)")
            } else {
                logger.info("Banner solicitado ao centro de notificações.")
            }
        }
    }

    private func clearBanner() {
        let center = UNUserNotificationCenter.current()
        center.removePendingNotificationRequests(withIdentifiers: [Self.notificationID])
        center.removeDeliveredNotifications(withIdentifiers: [Self.notificationID])
    }

    private func stop(_ reason: String) {
        stopped = true
        clearBanner()
        finishBroadcastWithError(NSError(domain: "WorkKitPilot", code: 2,
            userInfo: [NSLocalizedDescriptionKey: reason]))
    }
}
