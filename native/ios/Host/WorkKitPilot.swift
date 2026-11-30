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
    @State private var status = "Pronto para iniciar. Validação de ofertas."
    @State private var report = ""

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
                    Button("Controle A • captura desligada") {
                        Task { await scheduleControlNotification(label: "A · sem captura") }
                    }.disabled(working)
                    Button("Controle B • captura ligada") {
                        Task { await scheduleControlNotification(label: "B · com captura") }
                    }.disabled(working)
                    Button("Atualizar cartão de controle no Lab") {
                        Task { await updateActivityControl() }
                    }.disabled(working)
                    Text("Os controles A e B são avisos de 5 segundos. Use as condições indicadas e aguarde no mesmo app Demo. O cartão de controle confirma a atualização pelo Lab.")
                        .font(.footnote)
                }
                Section("2. Autorizar a captura pelo iOS") {
                    HStack {
                        Text("Iniciar ou parar transmissão")
                        Spacer()
                        BroadcastPicker().frame(width: 44, height: 44)
                            .accessibilityLabel("Controle de captura do iOS")
                    }
                    Text("Ao iniciar, o iOS captura a tela. Use apenas em telas de oferta autorizadas e pare antes de abrir telas privadas. A análise é local, sem guardar imagens nem o texto capturado. O aviso contém apenas os dados da oferta. A sessão dura até 10 minutos.")
                        .font(.footnote)
                }
                Section("Diagnóstico local") {
                    Button("Ler avisos entregues e estado do cartão") {
                        Task { await refreshReport() }
                    }
                    if !report.isEmpty {
                        Text(report).font(.caption.monospaced()).textSelection(.enabled)
                    }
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
            .navigationTitle("Work Kit Validação")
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

    private func scheduleControlNotification(label: String) async {
        let center = UNUserNotificationCenter.current()
        let settings = await center.notificationSettings()
        guard settings.authorizationStatus == .authorized else {
            status = "A autorização de avisos não está disponível para este build."
            return
        }
        let request = PresentationProbe.request(id: PresentationProbe.controlPrefix + UUID().uuidString,
            title: "Work Kit Lab • " + label, body: "Controle do app principal. Sem análise de oferta.",
            values: ["route": label, "requestMs": PresentationProbe.millis(Date())],
            trigger: UNTimeIntervalNotificationTrigger(timeInterval: 5, repeats: false))
        do {
            try await center.add(request)
            status = "Controle solicitado. Abra o Demo agora e observe por 8 segundos."
        } catch { status = "Falha ao solicitar o controle: " + error.localizedDescription }
    }

    private func updateActivityControl() async {
        guard let activity = Activity<OfferActivity>.activities.first(where: {
            $0.attributes.sessionExpires > Date() && [.active, .stale].contains($0.activityState)
        }) else {
            status = "Prepare primeiro uma Atividade ao Vivo."
            return
        }
        let expires = PresentationProbe.deadline(requestedAt: Date(), sessionExpires: activity.attributes.sessionExpires)
        let state = OfferActivity.ContentState(phase: .control, expires: expires)
        await activity.update(ActivityContent(state: state, staleDate: expires))
        status = "Atualização de controle solicitada pelo Lab. Confira no cartão da tela bloqueada."
    }

    private func refreshReport() async {
        let center = UNUserNotificationCenter.current()
        let settings = await center.notificationSettings()
        let activity = Activity<OfferActivity>.activities.map {
            "\($0.activityState) / \($0.content.state.phase.rawValue)"
        }.joined(separator: ", ")
        let items = await center.deliveredNotifications()
        let relevant = items.filter {
            let id = $0.request.identifier
            return id.hasPrefix(PresentationProbe.offerPrefix) || id.hasPrefix(PresentationProbe.controlPrefix)
        }.sorted { $0.date < $1.date }.suffix(16)
        var lines = [
            "Cartões no Lab: " + (activity.isEmpty ? "nenhum" : activity),
            "Avisos do piloto na Central: \(relevant.count)",
            "Alertas=\(settings.alertSetting.rawValue) Central=\(settings.notificationCenterSetting.rawValue) Resumo=\(settings.scheduledDeliverySetting.rawValue)"
        ]
        for item in relevant {
            let info = item.request.content.userInfo
            let route = info["route"] as? String ?? ""
            let trace = info["trace"] as? String ?? ""
            let fields = ["frameMs","ocrMs","requestMs","processingMs"].compactMap { key in
                (info[key] as? NSNumber).map { key + "=" + $0.stringValue }
            }.joined(separator: " ")
            lines.append("[\(trace)] \(route) \(info["offer"] as? String ?? "")")
            lines.append(fields + " entregueMs=\(PresentationProbe.millis(item.date))")
        }
        report = lines.joined(separator: "\n")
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
