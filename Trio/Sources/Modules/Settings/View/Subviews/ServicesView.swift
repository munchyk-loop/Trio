import HealthKit
import SwiftUI

struct ServicesView: View {
    var body: some View {
        SettingsScreen("Services") {
            SettingsGroup {
                if HKHealthStore.isHealthDataAvailable() {
                    SettingsLinkRow(title: "Apple Health", destination: .healthkit, symbol: "heart.fill")
                }
                SettingsLinkRow(title: "Nightscout", destination: .nighscoutConfig, symbol: "network")
                SettingsLinkRow(title: "Tidepool", destination: .tidepoolConfig, symbol: "water.waves")
                SettingsLinkRow(title: "Glooko", destination: .settingsComingSoon("Glooko"), symbol: "drop")
            }
            SettingsGroup {
                SettingsLinkRow(title: "Shortcuts", destination: .shortcutsConfig, symbol: "square.stack.3d.up")
            }
        }
    }
}
