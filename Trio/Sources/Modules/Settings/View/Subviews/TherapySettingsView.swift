import SwiftUI
import Swinject

struct TherapySettingsView: View {
    let resolver: Resolver
    @AppStorage("settingsCarbSensitivityDraft") private var carbSensitivity: Int?
    @State private var targets: String?
    @State private var rates: String?
    @State private var sensitivities: String?
    @State private var ratios: String?

    var body: some View {
        SettingsScreen("Therapy") {
            SettingsGroup(title: "Glucose") {
                SettingsLinkRow(title: "Targets", destination: .targetsEditor, value: targets)
            }
            SettingsGroup(title: "Insulin") {
                SettingsLinkRow(title: "Basal Rates", destination: .basalProfileEditor, value: rates)
                SettingsLinkRow(title: "Insulin Sensitivities", destination: .isfEditor, value: sensitivities)
                SettingsLinkRow(title: "Carb Ratios", destination: .crEditor, value: ratios)
            }
            SettingsGroup(title: "Carbs") {
                SettingsLinkRow(
                    title: "Carb Sensitivities",
                    destination: .settingsCarbSensitivity,
                    value: carbSensitivity?.formatted()
                )
            }
        }
        .onAppear(perform: loadSummaries)
    }

    private func loadSummaries() {
        guard let storage = resolver.resolve(FileStorage.self) else { return }
        let target = storage.retrieve(OpenAPS.Settings.bgTargets, as: BGTargets.self)
        let isf = storage.retrieve(OpenAPS.Settings.insulinSensitivities, as: InsulinSensitivities.self)
        let basal = storage.retrieve(OpenAPS.Settings.basalProfile, as: [BasalProfileEntry].self)
        let carb = storage.retrieve(OpenAPS.Settings.carbRatios, as: CarbRatios.self)
        let units = resolver.resolve(SettingsManager.self)?.settings.units ?? .mgdL
        targets = summary(target?.targets.map { $0.low.formatted(for: units) })
        sensitivities = summary(isf?.sensitivities.map { $0.sensitivity.formatted(for: units) })
        rates = summary(basal?.map { $0.rate.formatted() })
        ratios = summary(carb?.schedule.map { $0.ratio.formatted() })
    }

    private func summary(_ values: [String]?) -> String? {
        guard let values, !values.isEmpty else { return nil }
        let preview = values.prefix(2).joined(separator: " · ")
        return values.count > 2 ? "\(preview) …" : preview
    }
}

extension Settings {
    struct CarbSensitivityView: View {
        @AppStorage("settingsCarbSensitivityDraft") private var draft: Int?

        var body: some View {
            SettingsScreen("Carb Sensitivities") {
                SettingsGroup(description: "Changes are saved as a draft.") {
                    SettingsWheelRow(
                        title: "Carb Sensitivities", selection: $draft,
                        choices: [nil] + (1 ... 100).map(Optional.some),
                        label: { $0?.formatted() ?? String(localized: "Not Set") }
                    )
                }
            }
        }
    }
}
