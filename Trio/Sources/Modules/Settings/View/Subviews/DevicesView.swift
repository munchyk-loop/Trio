import SwiftUI

struct DevicesView: View {
    var body: some View {
        SettingsPage {
            Section {
                NavigationLink("CGM", value: Screen.cgm)
                NavigationLink("Insulin Pump", value: Screen.pumpConfig)
            }
            .settingsCard()

            Section {
                SettingsUpcomingRow("Site Tracker")
            }
            .settingsCard()

            Section {
                NavigationLink("Smart Watch", value: Screen.watch)
            }
            .settingsCard()
        }
        .navigationTitle("Devices")
    }
}
