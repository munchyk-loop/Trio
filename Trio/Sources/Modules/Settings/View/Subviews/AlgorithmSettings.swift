import SwiftUI

struct AlgorithmSettings: View {
    var body: some View {
        SettingsScreen("Algorithm") {
            SettingsGroup {
                SettingsLinkRow(title: "Dynamic ISF", destination: .settingsDynamicISF)
                SettingsLinkRow(title: "Bolus Delivery", destination: .settingsBolusDelivery)
            }
            SettingsGroup {
                SettingsLinkRow(title: "Advanced", destination: .settingsAlgorithmAdvanced)
            }
        }
    }
}
