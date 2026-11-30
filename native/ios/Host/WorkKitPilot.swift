import ActivityKit
import ReplayKit
import SwiftUI
import UserNotifications

@main
struct WorkKitPilotApp: App {
    var body: some Scene {
        WindowGroup { PilotView() }
    }
}

private struct PilotView: View {
    @State private var working = false
    @State private var status = "Pronto para iniciar. Piloto sem App Group."

    var body: some View {
        NavigationStack {
            Form {
                Section("1. Preparar a apresentação") {
                    Button("Preparar Atividade ao Vivo") {
                        Task { await prepareActivity() }
                    }.disabled(working)
                    Button("Permitir banners de notificação") {
                        Task { await enableNotifications() }
                    }.disabled(working)
                    Button("Enviar aviso de controle em 5 segundos") {
                        Task { await scheduleControlNotification() }
                    }.disabled(working)
                    Text("O aviso de controle verifica se o iOS exibe notificações deste app. Ele é separado da leitura automática.")
                        .font(.footnote)
                }
                Section("2. Autorizar a captura pelo iOS") {
                    HStack {
                        Text("Iniciar ou parar transmissão")
                        Spacer()
                        BroadcastPicker().frame(width: 44, height: 44)
                            .accessibilityLabel("Controle de captura do iOS")
                    }
                    Text("Use somente com o app de ofertas fictícias. Mantenha o microfone desligado. O piloto analisa a tela localmente e para ao vencer a sessão de 10 minutos.")
                        .font(.footnote)
                }
                Section("Estado") {
                    Text(status)
                    Button("Encerrar Atividade ao Vivo", role: .destructive) {
                        Task {
                            await endActivities()
                            status = "Atividade encerrada. Para parar a captura, use o controle do iOS."
                        }
                    }.disabled(working)
                }
            }
            .navigationTitle("Work Kit Lab")
        }
    }

    private func prepareActivity() async {
        guard !working else { return }
        working = true
        defer { working = false }
        guard ActivityAuthorizationInfo().areActivitiesEnabled else {
            status = "Atividades ao Vivo estão desativadas. É possível testar o banner separadamente."
            return
        }
        await endActivities()
        let expires = Date().addingTimeInterval(600)
        do {
            _ = try Activity.request(
                attributes: OfferActivity(session: UUID().uuidString, sessionExpires: expires),
                content: ActivityContent(state: .init(phase: .waiting, expires: expires), staleDate: expires)
            )
            status = "Atividade preparada. Inicie a captura e abra as ofertas fictícias."
        } catch {
            status = "Atividade indisponível: " + error.localizedDescription
        }
    }

    private func enableNotifications() async {
        do {
            let allowed = try await UNUserNotificationCenter.current().requestAuthorization(options: [.alert])
            status = allowed ? "Avisos autorizados. Confira se Banners estão ativos nos Ajustes."
                             : "Avisos desativados. Você pode habilitá-los nos Ajustes."
        } catch {
            status = "Não foi possível solicitar notificações."
        }
    }

    private func scheduleControlNotification() async {
        let center = UNUserNotificationCenter.current()
        guard await center.notificationSettings().authorizationStatus == .authorized else {
            status = "Autorize os banners primeiro."
            return
        }
        let content = UNMutableNotificationContent()
        content.title = "Work Kit Lab • controle"
        content.body = "Aviso de teste do app. Nenhuma oferta foi analisada."
        do {
            try await center.add(UNNotificationRequest(identifier: "workkit.lab.control",
                content: content, trigger: UNTimeIntervalNotificationTrigger(timeInterval: 5, repeats: false)))
            status = "Aviso programado. Abra outro app agora para verificar o banner."
        } catch { status = "Não foi possível agendar o aviso de controle." }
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
