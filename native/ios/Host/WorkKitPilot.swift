import ReplayKit
import SwiftUI
import UserNotifications
import UIKit

@main
struct WorkKitPilotApp: App {
    var body: some Scene {
        WindowGroup { BetaHome() }
    }
}

private struct BetaHome: View {
    @Environment(\.scenePhase) private var scenePhase
    private let store = OfferPreferenceStore.shared()
    @State private var preferences = OfferPreferences()
    @State private var notificationsReady = false
    @State private var settingsReady = false
    @State private var captureConsent = false
    @State private var error: String?

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    Label("Assistente de ofertas", systemImage: "gauge.with.dots.needle.50percent")
                        .font(.title2.weight(.semibold))
                    Text("Compare o ganho por hora e por milha enquanto você vê uma oferta.")
                        .foregroundStyle(.secondary)
                }
                Section {
                    NavigationLink("Critérios gerais") {
                        OfferCriteriaEditor(title: "Critérios gerais", criteria: preferences.base) { criteria in
                            guard let criteria else { return false }
                            var updated = preferences
                            updated.base = criteria
                            return save(updated)
                        }
                    }
                    NavigationLink("Critérios por aplicativo") {
                        platformSettings
                    }
                } header: {
                    Text("Seus critérios")
                } footer: {
                    Text("O perfil Standard vem pronto para uso. Um aplicativo pode usar critérios próprios ou seguir os gerais. Mudanças valem na próxima transmissão.")
                }
                Section {
                    if !notificationsReady {
                        Button("Autorizar notificações") {
                            Task { await enableNotifications() }
                        }
                    }
                    Toggle("Autorizo a análise da tela nesta sessão", isOn: $captureConsent)
                        .disabled(!settingsReady)
                    if captureConsent && notificationsReady && settingsReady {
                        HStack {
                            Text("Iniciar ou parar análise")
                            Spacer()
                            BroadcastPicker().frame(width: 44, height: 44)
                                .accessibilityLabel("Controle de captura do iOS")
                        }
                        Text("Selecione USA Work Kit Capture, inicie a transmissão e abra o aplicativo de trabalho. Para parar, use o indicador do iOS. A sessão dura até 60 minutos.")
                            .font(.footnote)
                    }
                    if let error {
                        Text(error).foregroundStyle(.red)
                    }
                } header: {
                    Text("Captura")
                } footer: {
                    Text("O iOS indica quando a tela está sendo capturada. A análise acontece no aparelho, sem salvar imagens ou texto capturado. Pare antes de abrir telas privadas.")
                }
                Section("Como interpretar o aviso") {
                    ForEach(OfferBadge.allCases) { badge in
                        LabeledContent {
                            Text(badge.meaning)
                        } label: {
                            Text(badge.rawValue).fontWeight(.semibold)
                                .foregroundStyle(color(badge))
                        }
                    }
                }
                Section("Beta") {
                    NavigationLink("Enviar feedback") { BetaFeedback() }
                    NavigationLink("Diagnóstico de avisos") { BetaDiagnostics() }
                    NavigationLink("Privacidade") {
                        Form {
                            Text("A transmissão começa com a sua autorização no iOS. O app analisa a tela no aparelho e não salva imagens nem texto reconhecido.")
                            Text("Os critérios ficam no aparelho. Os avisos exibem os valores calculados e podem permanecer na Central de Notificações até que você os remova.")
                            Text("Você escolhe se quer enviar feedback e o que deseja compartilhar. Encerre a captura antes de abrir telas privadas.")
                        }
                        .navigationTitle("Privacidade")
                    }
                }
            }
            .navigationTitle("USA Work Kit")
            .task { await load() }
            .onChange(of: scenePhase) { _, phase in
                if phase == .active { Task { await refreshAuthorization() } }
            }
        }
    }

    private var platformSettings: some View {
        Form {
            ForEach(OfferPlatform.allCases) { platform in
                Section(platform.rawValue) {
                    Toggle("Analisar ofertas", isOn: Binding(
                        get: { !preferences.disabled.contains(platform) },
                        set: { enabled in
                            var updated = preferences
                            if enabled { updated.disabled.remove(platform) }
                            else { updated.disabled.insert(platform) }
                            _ = save(updated)
                        }
                    ))
                    NavigationLink(preferences.overrides[platform] == nil ? "Usando critérios gerais" : "Critérios próprios") {
                        OfferCriteriaEditor(title: platform.rawValue, criteria: preferences.criteria(for: platform),
                                            base: preferences.base, overridesBase: preferences.overrides[platform] != nil) { criteria in
                            var updated = preferences
                            updated.overrides[platform] = criteria
                            return save(updated)
                        }
                    }
                }
            }
            if let error { Text(error).foregroundStyle(.red) }
        }
        .navigationTitle("Por aplicativo")
        .navigationBarTitleDisplayMode(.inline)
    }

    private func color(_ badge: OfferBadge) -> Color {
        switch badge {
        case .take: return .green
        case .maybe: return .yellow
        case .skip: return .red
        }
    }

    private func load() async {
        do {
            guard let store else {
                error = "Esta instalação não tem a assinatura necessária para compartilhar critérios com a captura."
                return
            }
            preferences = try store.load()
            settingsReady = true
        } catch {
            self.error = "Não foi possível abrir os critérios. Salve novos critérios antes de iniciar."
        }
        await refreshAuthorization()
    }

    private func save(_ updated: OfferPreferences) -> Bool {
        guard let store else { return false }
        do {
            try store.save(updated)
            preferences = updated
            settingsReady = true
            error = nil
            return true
        } catch {
            self.error = "Não foi possível salvar os critérios."
            return false
        }
    }

    private func enableNotifications() async {
        do {
            let allowed = try await UNUserNotificationCenter.current().requestAuthorization(options: [.alert])
            error = allowed ? nil : "Ative as notificações do USA Work Kit nos Ajustes do iPhone."
        } catch {
            self.error = "Não foi possível solicitar notificações."
        }
        await refreshAuthorization()
    }

    private func refreshAuthorization() async {
        let settings = await UNUserNotificationCenter.current().notificationSettings()
        notificationsReady = settings.authorizationStatus == .authorized
            && settings.alertSetting == .enabled
    }
}

private struct BetaFeedback: View {
    @State private var platform = OfferPlatform.uber
    @State private var kind = "Sugestão"
    @State private var description = ""

    var body: some View {
        Form {
            Section {
                Picker("Aplicativo de trabalho", selection: $platform) {
                    ForEach(OfferPlatform.allCases) { item in Text(item.rawValue).tag(item) }
                }
                Picker("Assunto", selection: $kind) {
                    ForEach(["Sugestão", "Banner ausente", "Dados incorretos", "Classificação divergente",
                             "Captura interrompida", "Outro"], id: \.self) { Text($0) }
                }
                TextField("Conte o que esperava e o que aconteceu", text: $description, axis: .vertical)
                    .lineLimit(3...8)
            } footer: {
                Text("Inclua apenas detalhes da oferta necessários para entender o problema. Evite nomes, endereços, imagens da tela e credenciais.")
            }
            Section {
                ShareLink(item: feedback) { Label("Copiar ou compartilhar feedback", systemImage: "square.and.arrow.up") }
                Text("Para enviar ao responsável pela beta, copie o texto e use Enviar Feedback Beta na ficha do app no TestFlight.")
                    .font(.footnote)
            }
        }
        .navigationTitle("Feedback")
        .navigationBarTitleDisplayMode(.inline)
    }

    private var feedback: String {
        let version = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "beta"
        return "USA Work Kit \(version) · iOS \(UIDevice.current.systemVersion)\n\(platform.rawValue) · \(kind)\n\(description)"
    }
}

private struct BetaDiagnostics: View {
    @State private var messages: [String] = []

    var body: some View {
        List {
            if messages.isEmpty { Text("Nenhum aviso na Central de Notificações.") }
            ForEach(messages, id: \.self) { Text($0).font(.footnote).textSelection(.enabled) }
        }
        .navigationTitle("Diagnóstico")
        .task {
            let items = await UNUserNotificationCenter.current().deliveredNotifications()
            messages = items.filter { $0.request.identifier.hasPrefix(PresentationProbe.offerPrefix) }
                .sorted { $0.date > $1.date }.prefix(16).map { item in
                    let info = item.request.content.userInfo
                    let trace = info["trace"] as? String ?? ""
                    let processing = (info["processingMs"] as? NSNumber)?.stringValue ?? "?"
                    return "\(item.request.content.title)\n\(trace) · análise em \(processing) ms"
                }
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
