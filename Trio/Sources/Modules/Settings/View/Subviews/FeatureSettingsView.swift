import SwiftUI
import Swinject

struct FeatureSettingsView: BaseView {
    let resolver: Resolver
    @StateObject var state = UserInterfaceSettings.StateModel()
    @AppStorage("colorSchemePreference") private var appearance: ColorSchemeOption = .systemDefault

    var body: some View {
        SettingsScreen("Customize") {
            SettingsGroup(title: "App") {
                SettingsLinkRow(title: "Icon", destination: .iconConfig)
                SettingsWheelRow(
                    title: "Appearance",
                    selection: $appearance,
                    choices: ColorSchemeOption.allCases,
                    label: \.displayName
                )
            }
            SettingsGroup(
                description: "Display your current glucose in the notification badge on the Trio app icon.",
                help: .init(
                    title: "Show Glucose In Icon Badge",
                    detail: "iOS must allow badges for Trio. The badge shows a reading when Trio has current glucose data."
                )
            ) {
                SettingsToggleRow("Show Glucose In Icon Badge", isOn: $state.glucoseBadge)
            }
            SettingsGroup(title: "Home Screen") {
                SettingsLinkRow(title: "Graph", destination: .settingsGraph)
                SettingsLinkRow(title: "Statistics Bar", destination: .settingsStatisticsBar)
            }
            SettingsGroup(
                title: "Bolus Screen",
                description: "Receive a warning prior to a manual bolus when your current or forecasted glucose is very low.",
                help: .init(
                    title: "Very Low Glucose Warning",
                    detail: "With this switch on, Trio asks you to confirm before continuing with a manual bolus when it detects very low glucose."
                )
            ) {
                SettingsToggleRow("Very Low Glucose Warning", isOn: $state.confirmBolusWhenVeryLowGlucose)
            }
        }
        .onAppear(perform: configureView)
    }
}
