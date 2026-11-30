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
    private var realGate = OfferGate()
    private var lastScan = TimeInterval.zero
    private var deadline = TimeInterval.zero
    private var activityID: String?
    private var paused = false
    private var stopped = false
    private var receivedFrames = 0
    private var scannedFrames = 0
    private var nextHeartbeat = TimeInterval.zero
    private var submitted = 0
    private var preferences = OfferPreferences()

    override func broadcastStarted(withSetupInfo setupInfo: [String: NSObject]?) {
        guard engine != nil else {
            stop("Motor de análise indisponível.")
            return
        }
        guard let store = OfferPreferenceStore.shared(),
              let configured = try? store.load() else {
            stop("Não foi possível ler os critérios. Abra o USA Work Kit e confira a instalação.")
            return
        }
        preferences = configured
        deadline = ProcessInfo.processInfo.systemUptime + 3600
        activityID = candidateActivity(in: Activity<OfferActivity>.activities, now: Date())?.id
        logger.info("Broadcast começou às \(PresentationProbe.millis(Date()), privacy: .public) ms UTC.")
    }

    override func broadcastPaused() {
        paused = true
        liveGate = OfferGate()
        bannerGate = OfferGate()
        realGate = OfferGate()
        logger.info("Broadcast pausado pelo iOS.")
    }

    override func broadcastResumed() {
        paused = false
        logger.info("Broadcast retomado pelo iOS.")
    }

    override func broadcastFinished() {
        stopped = true
        logger.info("Broadcast encerrou. Frames \(self.receivedFrames) OCR \(self.scannedFrames).")
        if let activityID,
           let activity = Activity<OfferActivity>.activities.first(where: { $0.id == activityID }) {
            Task { await activity.end(nil, dismissalPolicy: .immediate) }
        }
    }

    override func processSampleBuffer(_ sampleBuffer: CMSampleBuffer, with sampleBufferType: RPSampleBufferType) {
        guard sampleBufferType == .video, !paused, !stopped else { return }
        let now = ProcessInfo.processInfo.systemUptime
        guard now < deadline else {
            stop("Sessão de captura encerrada após 60 minutos.")
            return
        }
        receivedFrames += 1
        if now >= nextHeartbeat {
            nextHeartbeat = now + 15
            logger.info("Frame às \(PresentationProbe.millis(Date()), privacy: .public) ms UTC. Recebidos \(self.receivedFrames) OCR \(self.scannedFrames).")
        }
        guard now - lastScan >= 0.75 else { return }
        lastScan = now
        guard let buffer = CMSampleBufferGetImageBuffer(sampleBuffer),
              CVPixelBufferGetHeight(buffer) >= CVPixelBufferGetWidth(buffer)
        else {
            observe("", frameAt: Date(), frameUptime: now)
            return
        }
        scannedFrames += 1
        let frameAt = Date()
        autoreleasepool {
            do {
                let text = try CaptureOCR.read(VNImageRequestHandler(cvPixelBuffer: buffer, orientation: .up))
                observe(text, frameAt: frameAt, frameUptime: now)
            } catch {
                observe("", frameAt: frameAt, frameUptime: now)
                let issue = error as NSError
                logger.error("Vision falhou. Domínio \(issue.domain, privacy: .public), código \(issue.code).")
            }
        }
    }

    private func observe(_ text: String, frameAt: Date, frameUptime: TimeInterval) {
        let signal = PilotSignal.read(from: text)
        let result = signal.flatMap { engine?.parse($0.parserInput(text)) }
        let candidate = signal == nil ? engine?.parseRealCandidate(text, preferences: preferences) : nil
        let recognizedAt = Date()
        let processingMs = Int((ProcessInfo.processInfo.systemUptime - frameUptime) * 1000)
        if let offer = liveGate.observe(signal == .live ? result : nil) {
            present(offer, live: true, frameAt: frameAt, recognizedAt: recognizedAt, processingMs: processingMs)
        }
        if let offer = bannerGate.observe(signal == .banner ? result : nil) {
            present(offer, live: false, frameAt: frameAt, recognizedAt: recognizedAt, processingMs: processingMs)
        }
        if let offer = realGate.observe(candidate) {
            present(offer, live: false, real: true, frameAt: frameAt, recognizedAt: recognizedAt, processingMs: processingMs)
        }
    }

    private func candidateActivity(in activities: [Activity<OfferActivity>], now: Date) -> Activity<OfferActivity>? {
        let candidates = activities.filter {
            $0.attributes.sessionExpires > now && [.active, .stale].contains($0.activityState)
        }
        if let activityID { return candidates.first { $0.id == activityID } }
        return candidates.count == 1 ? candidates.first : nil
    }

    private func present(_ offer: OfferResult, live: Bool, real: Bool = false, frameAt: Date, recognizedAt: Date, processingMs: Int) {
        if !real {
            guard submitted < 30 else { return }
            submitted += 1
        }
        let requestedAt = Date()
        let trace = String(UUID().uuidString.prefix(8))
        let activities = live ? Activity<OfferActivity>.activities : []
        let states = activities.map { String(describing: $0.activityState) }.joined(separator: ",")
        let summary = "\(offer.platform) total=\(offer.total) mi=\(offer.miles) min=\(offer.minutes) hora=\(offer.hourly) milha=\(offer.perMile) \(offer.verdict)"
        logger.info("[\(trace, privacy: .public)] \(summary, privacy: .private) quadro=\(PresentationProbe.millis(frameAt)) OCR=\(PresentationProbe.millis(recognizedAt)) solicitacao=\(PresentationProbe.millis(requestedAt)) processamento_ms=\(processingMs) atividades=\(states, privacy: .public)")

        if live, let activity = candidateActivity(in: activities, now: requestedAt) {
            activityID = activity.id
            let expires = PresentationProbe.deadline(requestedAt: requestedAt, sessionExpires: activity.attributes.sessionExpires)
            let state = OfferActivity.ContentState(phase: .offer, platform: offer.platform,
                total: offer.total, hourly: offer.hourly, perMile: offer.perMile,
                verdict: offer.verdict, expires: expires)
            let content = ActivityContent(state: state, staleDate: expires, relevanceScore: 100)
            Task { [logger] in
                await activity.update(content, alertConfiguration: AlertConfiguration(
                    title: "USA Work Kit", body: "Oferta fictícia analisada", sound: .default))
                let phase = activity.content.state.phase.rawValue
                logger.info("[\(trace, privacy: .public)] ActivityKit retornou, fase lida \(phase, privacy: .public).")
            }
            return
        }

        let reason = real ? "análise no aparelho" : !live ? "banner da extensão"
            : activities.isEmpty ? "fallback: nenhuma atividade visível"
            : "fallback: nenhuma atividade elegível e inequívoca"
        let currency = FloatingPointFormatStyle<Double>.Currency(code: "USD", locale: Locale(identifier: "en_US"))
        let marker = OfferBadge(rawValue: offer.verdict).map { $0.marker + " " } ?? ""
        let body = "\(offer.total.formatted(currency)) · \(offer.hourly.formatted(currency))/h · \(offer.perMile.formatted(currency))/mi"
        let request = PresentationProbe.request(id: PresentationProbe.offerPrefix + UUID().uuidString,
            title: "\(marker)\(offer.platform) — \(offer.verdict)", body: body + " · " + trace, values: [
                "trace": trace, "route": reason, "activity": states,
                "frameMs": PresentationProbe.millis(frameAt), "ocrMs": PresentationProbe.millis(recognizedAt),
                "requestMs": PresentationProbe.millis(requestedAt), "processingMs": processingMs,
                "offer": summary
            ])
        logger.info("[\(trace, privacy: .public)] UserNotifications: \(reason, privacy: .public).")
        UNUserNotificationCenter.current().add(request) { [logger] error in
            if let issue = error as NSError? {
                logger.error("[\(trace, privacy: .public)] Notificação rejeitada: \(issue.domain, privacy: .public) \(issue.code).")
            } else {
                logger.info("[\(trace, privacy: .public)] Pedido aceito às \(PresentationProbe.millis(Date())).")
            }
        }
    }

    private func stop(_ reason: String) {
        stopped = true
        logger.info("Broadcast interrompido pelo piloto. Frames \(self.receivedFrames) OCR \(self.scannedFrames).")
        finishBroadcastWithError(NSError(domain: "WorkKitPilot", code: 2,
            userInfo: [NSLocalizedDescriptionKey: reason]))
    }
}
