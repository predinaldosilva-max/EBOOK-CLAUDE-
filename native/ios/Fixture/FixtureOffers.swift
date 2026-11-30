import SwiftUI

@main
struct WorkKitFixtureApp: App {
    private let offers: [[String]] = [
        ["UberX", "$29.21", "12 min (4.9 mi)", "12 min (5.1 mi)"],
        ["Lyft", "$24.03", "6 min (2 mi)", "16 min (7.3 mi)"],
        ["DoorDash", "$18.50 guaranteed", "Total 4.2 mi", "Total 21 min"],
        ["Uber Eats", "$15.00", "Total 4 mi", "Total 24 min"],
        ["Instacart", "$37.00", "Total 7 mi", "Total 36 min", "12 items"],
    ]
    @State private var index: Int?
    @State private var sequence: [[String]] = []
    @State private var signal: PilotSignal = .live
    @State private var timing: Task<Void, Never>?

    var body: some Scene {
        WindowGroup {
            VStack(spacing: 20) {
                Text("Ofertas fictícias").font(.title2.bold())
                Button("Testar Atividade ao Vivo") { simulate(.live) }
                    .buttonStyle(.borderedProminent)
                Button("Testar banner de notificação") { simulate(.banner) }
                Button("Testar valores aleatórios") {
                    var rng = SystemRandomNumberGenerator()
                    simulate(.banner, rows: LabOffer.generate(using: &rng).map(\.lines))
                }
                Button("Parar") { timing?.cancel(); index = nil }
                if let index {
                    VStack(alignment: .leading, spacing: 8) {
                        Text(signal == .live ? PilotSignal.liveMarker : PilotSignal.bannerMarker).font(.headline)
                        ForEach(sequence[index], id: \.self) { Text($0).font(.title3) }
                    }
                    .padding(26)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(.white)
                    .foregroundStyle(.black)
                    .clipShape(.rect(cornerRadius: 16))
                } else {
                    Text("Aguardando próxima oferta.")
                }
            }
            .padding()
            .onDisappear { timing?.cancel() }
        }
    }

    private func simulate(_ channel: PilotSignal, rows: [[String]]? = nil) {
        signal = channel
        timing?.cancel()
        index = nil
        sequence = rows ?? offers
        timing = Task { @MainActor in
            for next in sequence.indices {
                do { try await Task.sleep(for: .seconds(4)) } catch { return }
                index = next
                do { try await Task.sleep(for: .seconds(12)) } catch { return }
                index = nil
            }
        }
    }
}
