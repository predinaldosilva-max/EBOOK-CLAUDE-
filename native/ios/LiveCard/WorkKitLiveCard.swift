import ActivityKit
import SwiftUI
import WidgetKit

@main
struct WorkKitLiveCard: Widget {
    var body: some WidgetConfiguration {
        ActivityConfiguration(for: OfferActivity.self) { context in
            VStack(alignment: .leading, spacing: 7) {
                Text("USA Work Kit Lab").font(.caption.weight(.semibold))
                if visible(context) {
                    offerDetails(context.state)
                } else {
                    Text(context.isStale ? "Oferta expirada" : context.state.phase == .control ? "Atualização de controle do Lab" : "Aguardando oferta fictícia")
                        .font(.subheadline)
                }
            }
            .padding(14)
            .activityBackgroundTint(Color.black.opacity(0.92))
            .activitySystemActionForegroundColor(.white)
            .foregroundStyle(.white)
        } dynamicIsland: { context in
            DynamicIsland {
                DynamicIslandExpandedRegion(.leading) {
                    Text(visible(context) ? context.state.platform : "Work Kit Lab")
                }
                DynamicIslandExpandedRegion(.trailing) {
                    if visible(context) { verdict(context.state.verdict) }
                }
                DynamicIslandExpandedRegion(.bottom) {
                    if visible(context) { offerDetails(context.state) }
                    else { Text("Aguardando oferta fictícia").font(.caption) }
                }
            } compactLeading: {
                Image(systemName: "car.fill").accessibilityLabel("Work Kit Lab")
            } compactTrailing: {
                if visible(context) { Text(usd(context.state.hourly) + "/h").font(.caption2) }
                else { Text("LAB").font(.caption2) }
            } minimal: {
                Image(systemName: "car.fill").accessibilityLabel("Work Kit Lab")
            }
        }
    }

    private func visible(_ context: ActivityViewContext<OfferActivity>) -> Bool {
        !context.isStale && context.state.phase == .offer
    }

    private func usd(_ value: Double) -> String {
        value.formatted(.currency(code: "USD").locale(Locale(identifier: "en_US")))
    }

    private func verdict(_ value: String) -> some View {
        Text(value).font(.caption.weight(.bold))
            .foregroundStyle(value == "TAKE" ? .green : value == "SKIP" ? .red : .yellow)
    }

    private func offerDetails(_ state: OfferActivity.ContentState) -> some View {
        HStack {
            Text(state.platform).font(.subheadline.weight(.semibold))
            Text(usd(state.total))
            Text(usd(state.hourly) + "/h")
            Text(usd(state.perMile) + "/mi")
            Spacer(minLength: 4)
            verdict(state.verdict)
        }
        .font(.caption.monospacedDigit())
        .minimumScaleFactor(0.75)
        .lineLimit(1)
    }
}
