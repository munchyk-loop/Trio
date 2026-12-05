import HealthKit
import SwiftUI

struct ServicesView: View {
    var body: some View {
        SettingsPage {
            Section {
                if HKHealthStore.isHealthDataAvailable() {
                    NavigationLink("Apple Health", value: Screen.healthkit)
                }
                NavigationLink("Nightscout", value: Screen.nighscoutConfig)
                NavigationLink("Tidepool", value: Screen.tidepoolConfig)
                SettingsUpcomingRow("Glooko")
            }
            .settingsCard()

            Section {
                NavigationLink("Shortcuts", value: Screen.shortcutsConfig)
            }
            .settingsCard()
        }
        .navigationTitle("Services")
    }
}
