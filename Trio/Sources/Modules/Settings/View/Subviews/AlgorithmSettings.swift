import SwiftUI

struct AlgorithmSettings: View {
    var body: some View {
        SettingsPage {
            Section {
                NavigationLink("Dynamic ISF", value: Screen.dynamicISF)
                NavigationLink("Bolus Delivery", value: Screen.settingsBolusDelivery)
            }
            .settingsCard()

            Section {
                NavigationLink("Advanced", value: Screen.settingsAlgorithmAdvanced)
            }
            .settingsCard()

        }
        .navigationTitle("Algorithm")
    }
}
