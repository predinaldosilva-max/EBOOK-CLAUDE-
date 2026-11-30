import ActivityKit
import ReplayKit
import SwiftUI

@main
struct WorkKitPilotApp: App {
    var body: some Scene {
        WindowGroup { PilotView() }
    }
}

private struct PilotView: View {
    @Environment(\.scenePhase) private var scenePhase
    @State private var prepared = false
    @State private var working = false
    @State private var status = ""

    var body: some View {
        NavigationStack {
            Form {
                Section("Captura autorizada") {
                    Text("Use somente com o app de ofertas fictícias do teste. Nenhum quadro ou áudio é salvo ou transmitido.")
                    if prepared {
                        HStack {
                            Text("Abrir controle de captura do iOS")
                            Spacer()
                            BroadcastPicker().frame(width: 44, height: 44)
                                .accessibilityLabel("Iniciar ou parar a captura no iOS")
                        }
                        Button("Encerrar análise", role: .destructive) {
                            Task { await endSession() }
                        }.disabled(working)
                    } else {
                        Button("Preparar sessão de 10 minutos") {
                            Task { await prepareSession() }
                        }.disabled(working)
                    }
                }
                Section("Estado do teste") {
                    Text(status)
                    Button("Atualizar estado", action: refresh)
                }
            }
            .navigationTitle("Work Kit Lab")
        }
        .task { refresh() }
        .onChange(of: scenePhase) { _, phase in
            if phase == .active { refresh() }
        }
    }

    private func refresh() {
        prepared = PilotSession.load() != nil
        status = PilotSession.status()
    }

    private func prepareSession() async {
        guard !working else { return }
        working = true
        defer { working = false }
        guard PilotSession.storage != nil else {
            status = "A assinatura do app precisa habilitar o App Group."
            return
        }
        guard ActivityAuthorizationInfo().areActivitiesEnabled else {
            status = "Atividades ao Vivo estão desativadas neste aparelho."
            return
        }
        await endActivities()
        let id = UUID().uuidString
        let expires = Date().addingTimeInterval(600)
        do {
            let activity = try Activity.request(
                attributes: OfferActivity(session: id),
                content: ActivityContent(state: .init(phase: .waiting, expires: expires), staleDate: expires)
            )
            do {
                try PilotSession.save(PilotSession(id: id, activityID: activity.id, expires: expires))
            } catch {
                await activity.end(nil, dismissalPolicy: .immediate)
                throw error
            }
            PilotSession.status("Sessão preparada. Autorize a captura no controle ao lado.")
            refresh()
        } catch {
            status = error.localizedDescription
        }
    }

    private func endSession() async {
        guard !working else { return }
        working = true
        defer { working = false }
        PilotSession.clear()
        await endActivities()
        PilotSession.status("Análise encerrada. Use o controle do iOS se a captura ainda estiver ativa.")
        refresh()
    }

    private func endActivities() async {
        for activity in Activity<OfferActivity>.activities {
            await activity.end(nil, dismissalPolicy: .immediate)
        }
    }
}

private struct BroadcastPicker: UIViewRepresentable {
    func makeUIView(context: Context) -> RPSystemBroadcastPickerView {
        let view = RPSystemBroadcastPickerView()
        // Resolve the installed identifier after development re-signing.
        if let url = Bundle.main.builtInPlugInsURL,
           let plugins = try? FileManager.default.contentsOfDirectory(at: url, includingPropertiesForKeys: nil),
           let capture = plugins.compactMap({ Bundle(url: $0) }).first(where: { plugin in
               let info = plugin.object(forInfoDictionaryKey: "NSExtension") as? [String: Any]
               return info?["NSExtensionPointIdentifier"] as? String == "com.apple.broadcast-services-upload"
           }) {
            view.preferredExtension = capture.bundleIdentifier
        } else {
            view.preferredExtension = Bundle.main.object(forInfoDictionaryKey: "WorkKitCaptureBundle") as? String
        }
        view.showsMicrophoneButton = false
        return view
    }

    func updateUIView(_ uiView: RPSystemBroadcastPickerView, context: Context) {}
}
