import SwiftUI

struct TherapySettingsView: View {
    var body: some View {
        SettingsPage {
            Section {
                NavigationLink("Targets", value: Screen.targetsEditor)
            } header: {
                Text("Glucose").textCase(nil)
            }
            .settingsCard()

            Section {
                NavigationLink("Basal Rates", value: Screen.basalProfileEditor)
                NavigationLink("Insulin Sensitivities", value: Screen.isfEditor)
                NavigationLink("Carb Ratios", value: Screen.crEditor)
            } header: {
                Text("Insulin").textCase(nil)
            }
            .settingsCard()

            Section {
                SettingsUpcomingRow("Carb Sensitivities")
            } header: {
                Text("Carbs").textCase(nil)
            }
            .settingsCard()

            Section {
                NavigationLink("Therapy Profiles", value: Screen.therapyProfiles)
            }
            .settingsCard()
        }
        .navigationTitle("Therapy")
    }
}
