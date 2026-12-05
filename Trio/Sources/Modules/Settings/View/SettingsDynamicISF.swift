import SwiftUI
import Swinject

extension Settings {
    struct DynamicISFView: BaseView {
        let resolver: Resolver
        @StateObject var state = DynamicSettings.StateModel()

        var body: some View {
            let settings = PickerSettingsProvider.shared.settings
            SettingsScreen("Dynamic ISF") {
                SettingsNotice(
                    description: "Dynamic ISF automatically adjusts your ISF as your insulin needs change, helping to keep you in range throughout the day.",
                    help: .init(
                        title: "Dynamic ISF",
                        detail: "Dynamic ISF uses glucose readings and recent insulin use to adjust sensitivity."
                    )
                )
                SettingsGroup(
                    title: "ISF Adjustment",
                    description: "Choose how DyISF calculates ISF adjustments.",
                    help: .init(
                        title: "Adjustment Method",
                        detail: "Logarithmic and Sigmoid adjust insulin sensitivity using different curves."
                    )
                ) {
                    SettingsWheelRow(
                        title: "Adjustment Method",
                        selection: $state.dynamicSensitivityType,
                        choices: DynamicSettings.DynamicSensitivityType.allCases,
                        label: \.displayName
                    )
                    .disabled(!state.hasValidTDD)
                }
                if !state.hasValidTDD {
                    Text("Dynamic ISF requires sufficient insulin delivery history.")
                        .font(.footnote).foregroundStyle(.secondary)
                        .padding(.horizontal, 16)
                }
                if state.dynamicSensitivityType != .disabled {
                    SettingsGroup(
                        description: "Choose how quickly and strongly DyISF adjusts your ISF in response to changing glucose levels.",
                        help: .init(
                            title: "Adjustment Factor",
                            detail: "The factor changes how responsive the selected adjustment method is to changes in glucose."
                        )
                    ) {
                        if state.dynamicSensitivityType == .sigmoid {
                            SettingsNumberRow(
                                title: "Adjustment Factor",
                                selection: $state.adjustmentFactorSigmoid,
                                setting: settings.adjustmentFactorSigmoid
                            )
                        } else {
                            SettingsNumberRow(
                                title: "Adjustment Factor",
                                selection: $state.adjustmentFactor,
                                setting: settings.adjustmentFactor
                            )
                        }
                    }
                    SettingsGroup(
                        description: "Choose how much your recent vs historical insulin use contributes to DyISF calculations.",
                        help: .init(
                            title: "Recent and Historical",
                            detail: "Recent insulin use covers the last 24 hours. Historical insulin use is based on the previous 10 days."
                        )
                    ) {
                        slider
                    }
                    SettingsGroup(
                        title: "Basal Adjustment",
                        description: "Choose how DyISF calculates basal rate adjustments.",
                        help: .init(
                            title: "Basal Adjustment",
                            detail: "TDD uses the weighted total daily dose to calculate basal adjustments."
                        )
                    ) {
                        SettingsWheelRow(
                            title: "Adjustment Method",
                            selection: $state.tddAdjBasal,
                            choices: [false, true],
                            label: { $0 ? String(localized: "TDD") : String(localized: "Autosens") },
                            searchTarget: "Basal Adjustment Method"
                        )
                    }
                }
                SettingsGroup(
                    title: "Target Adjustment",
                    description: "Choose how DyISF adjusts your glucose target in response to changing insulin sensitivity.",
                    help: .init(
                        title: "Target Adjustment",
                        detail: "The two switches control whether sensitivity and resistance can change the glucose target."
                    )
                ) {
                    SettingsToggleRow("Raise Target When Sensitive", isOn: $state.sensitivityRaisesTarget)
                    SettingsToggleRow("Lower Target When Resistant", isOn: $state.resistanceLowersTarget)
                }
            }
            .onAppear(perform: configureView)
        }

        private var slider: some View {
            let fraction = NSDecimalNumber(decimal: state.weightPercentage).doubleValue
            let recent = fraction.formatted(.percent)
            let historical = (1 - fraction).formatted(.percent)
            return VStack(spacing: 8) {
                HStack(spacing: 7) {
                    Text(recent)
                    Slider(value: Binding(
                        get: { fraction },
                        set: { state.weightPercentage = Decimal($0) }
                    ), in: 0.05 ... 1, step: 0.05)
                        .accessibilityLabel("Recent insulin use")
                        .accessibilityValue(recent)
                    Text(historical)
                }
                .font(.caption.monospacedDigit())
                HStack {
                    Text("Recent")
                    Spacer()
                    Text("Historical")
                }
                .font(.footnote)
            }
            .settingsRowSurface()
            .settingsAnchor("Recent / Historical")
        }
    }
}
