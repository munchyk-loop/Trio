import SwiftUI
import Swinject

struct FeatureSettingsView: BaseView {
    let resolver: Resolver
    @StateObject var state = UserInterfaceSettings.StateModel()
    @EnvironmentObject private var appIcons: Icons
    @AppStorage("colorSchemePreference") private var appearance: ColorSchemeOption = .systemDefault

    var body: some View {
        SettingsPage {
            Section {
                NavigationLink(value: Screen.iconConfig) {
                    HStack {
                        Text("Icon")
                        Spacer()
                        Image(appIcons.appIcon.rawValue)
                            .resizable()
                            .scaledToFit()
                            .frame(width: 32, height: 32)
                            .clipShape(.rect(cornerRadius: 7))
                            .accessibilityHidden(true)
                    }
                }
                Picker("Appearance", selection: $appearance) {
                    ForEach(ColorSchemeOption.allCases) { choice in
                        Text(choice.displayName).tag(choice)
                    }
                }
                .settingsSearchTarget(label: String(localized: "Appearance"))
            } header: {
                Text("App").textCase(nil)
            }
            .settingsCard()

            Section {
                Toggle("Show Glucose In Icon Badge", isOn: $state.glucoseBadge)
                    .settingsSearchTarget(label: String(localized: "Show Glucose In Icon Badge"))
            } footer: {
                Text("Display your current glucose in the notification badge on the Trio app icon.")
            }
            .settingsCard()

            Section {
                NavigationLink("Graph", value: Screen.settingsGraph)
                NavigationLink("Statistics Bar", value: Screen.settingsStatisticsBar)
            } header: {
                Text("Home Screen").textCase(nil)
            }
            .settingsCard()

            Section {
                Toggle("Very Low Glucose Warning", isOn: $state.confirmBolusWhenVeryLowGlucose)
                    .settingsSearchTarget(label: String(localized: "Very Low Glucose Warning"))
            } header: {
                Text("Bolus Screen").textCase(nil)
            } footer: {
                Text("Receive a warning prior to a manual bolus when your current or forecasted glucose is very low.")
            }
            .settingsCard()
        }
        .onAppear(perform: configureView)
        .navigationTitle("Customize")
        .settingsHighlightScroll()
    }
}
