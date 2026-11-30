import ActivityKit
import CoreMedia
import Foundation
import ReplayKit
import Vision

final class SampleHandler: RPBroadcastSampleHandler {
    private let engine = OfferEngine(bundle: .main)
    private var gate = OfferGate()
    private var lastScan = TimeInterval.zero
    private var session: PilotSession?
    private var paused = false
    private var stopped = false

    override func broadcastStarted(withSetupInfo setupInfo: [String: NSObject]?) {
        guard engine != nil, let prepared = PilotSession.load() else {
            stop("Abra o Work Kit Lab e prepare a sessão antes de iniciar a captura.")
            return
        }
        session = prepared
        PilotSession.status("Captura autorizada. Aguardando uma oferta fictícia.")
    }

    override func broadcastPaused() {
        paused = true
        gate = OfferGate()
        PilotSession.status("Captura pausada pelo iOS.")
    }

    override func broadcastResumed() {
        paused = false
        PilotSession.status("Captura retomada.")
    }

    override func broadcastFinished() {
        stopped = true
        if PilotSession.load()?.id == session?.id {
            PilotSession.clear()
            PilotSession.status("Captura encerrada.")
        }
        if let activity = currentActivity() {
            Task { await activity.end(nil, dismissalPolicy: .immediate) }
        }
    }

    override func processSampleBuffer(_ sampleBuffer: CMSampleBuffer, with sampleBufferType: RPSampleBufferType) {
        guard sampleBufferType == .video, !paused, !stopped else { return }
        let now = ProcessInfo.processInfo.systemUptime
        guard now - lastScan >= 0.75 else { return }
        lastScan = now
        guard let session, let current = PilotSession.load(), current.id == session.id else {
            stop("Sessão encerrada ou expirada.")
            return
        }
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
            if let offer = gate.observe(engine?.parse(lines.joined(separator: "\n"))) {
                publish(offer)
            }
        } catch {
            _ = gate.observe(nil)
            PilotSession.status("Vision não conseguiu analisar este quadro.")
        }
    }

    private func currentActivity() -> Activity<OfferActivity>? {
        Activity<OfferActivity>.activities.first { $0.id == session?.activityID }
    }

    private func publish(_ offer: OfferResult) {
        guard let activity = currentActivity() else {
            PilotSession.status("Oferta detectada. A extensão não encontrou a Atividade ao Vivo.")
            return
        }
        let expiry = Date().addingTimeInterval(12)
        let state = OfferActivity.ContentState(phase: .offer, platform: offer.platform,
            total: offer.total, hourly: offer.hourly, perMile: offer.perMile,
            verdict: offer.verdict, expires: expiry)
        let content = ActivityContent(state: state, staleDate: expiry, relevanceScore: 100)
        PilotSession.status("Oferta detectada. Atualização enviada ao ActivityKit.")
        Task {
            await activity.update(content,
                alertConfiguration: AlertConfiguration(title: "USA Work Kit",
                    body: "Oferta fictícia analisada", sound: .default))
        }
    }

    private func stop(_ reason: String) {
        stopped = true
        PilotSession.status(reason)
        finishBroadcastWithError(NSError(domain: "WorkKitPilot", code: 2,
            userInfo: [NSLocalizedDescriptionKey: reason]))
    }
}
