import SwiftUI

struct OfferCriteriaEditor: View {
    let title: String
    let base: OfferCriteria?
    let save: (OfferCriteria?) -> Bool

    @Environment(\.dismiss) private var dismiss
    @State private var fields: [Field: String]
    @State private var includePickup: Bool
    @State private var overridesBase: Bool
    @State private var saveFailed = false

    init(title: String, criteria: OfferCriteria, base: OfferCriteria? = nil,
         overridesBase: Bool = true, save: @escaping (OfferCriteria?) -> Bool) {
        self.title = title
        self.base = base
        self.save = save
        _fields = State(initialValue: Field.values(criteria))
        _includePickup = State(initialValue: criteria.includePickup)
        _overridesBase = State(initialValue: overridesBase)
    }

    var body: some View {
        Form {
            if base != nil {
                Section {
                    Toggle("Usar critérios próprios", isOn: $overridesBase)
                } footer: {
                    Text("Ao desativar, este aplicativo volta a usar os critérios gerais.")
                }
            }
            if overridesBase {
                Section("Ganhos e limites") {
                    ForEach(Field.allCases) { field in
                        TextField(field.rawValue, text: Binding(
                            get: { fields[field, default: ""] },
                            set: { fields[field] = $0 }
                        ))
                        .keyboardType(.decimalPad)
                        .accessibilityLabel(field.rawValue)
                        .modifier(FieldLabel(field: field))
                    }
                    Toggle("Incluir deslocamento até a coleta", isOn: $includePickup)
                }
                Section("Perfis prontos") {
                    ForEach(OfferProfile.allCases) { profile in
                        Button(profile.rawValue) {
                            fields = Field.values(profile.criteria)
                            includePickup = profile.criteria.includePickup
                        }
                    }
                }
            }
            if saveFailed {
                Text("Não foi possível gravar os critérios neste aparelho.")
                    .foregroundStyle(.red)
            }
        }
        .navigationTitle(title)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .confirmationAction) {
                Button("Salvar") {
                    if save(overridesBase ? criteria : nil) {
                        dismiss()
                    } else {
                        saveFailed = true
                    }
                }
                .disabled(overridesBase && criteria == nil)
            }
        }
    }

    private var criteria: OfferCriteria? {
        func number(_ field: Field) -> Double? {
            fields[field].flatMap { Double($0.trimmingCharacters(in: .whitespaces)
                .replacingOccurrences(of: ",", with: ".")) }
        }
        guard let hourly = number(.hourly), let mile = number(.mile),
              let distance = number(.distance), let duration = number(.duration),
              let cost = number(.cost) else { return nil }
        let value = OfferCriteria(minHourly: hourly, minMile: mile, maxMiles: distance,
                                  maxMinutes: duration, costPerMile: cost, includePickup: includePickup)
        return value.valid ? value : nil
    }

    private enum Field: String, CaseIterable, Identifiable {
        case hourly = "Mínimo por hora (US$)"
        case mile = "Mínimo por milha (US$)"
        case distance = "Distância máxima (mi)"
        case duration = "Tempo máximo (min)"
        case cost = "Custo por milha (US$)"

        var id: Self { self }

        static func values(_ criteria: OfferCriteria) -> [Self: String] {
            [.hourly: String(criteria.minHourly), .mile: String(criteria.minMile),
             .distance: String(criteria.maxMiles), .duration: String(criteria.maxMinutes),
             .cost: String(criteria.costPerMile)]
        }
    }

    private struct FieldLabel: ViewModifier {
        let field: Field

        func body(content: Content) -> some View {
            LabeledContent(field.rawValue) {
                content.multilineTextAlignment(.trailing)
            }
        }
    }
}
