import SwiftUI
import Swinject

/// Routes to the existing editor, including its units, validation, and save behavior.
struct SettingsEditorLink: View {
    let title: LocalizedStringKey
    let screen: Screen
    let setting: String
    var value: Text?
    var searchLabel: String?

    var body: some View {
        NavigationLink(value: SearchResultTarget(screen: screen, scrollLabel: setting)) {
            SettingsRow(title: title, value: value)
        }
        .modifier(SettingsEditorSearchTarget(label: searchLabel))
    }
}

private struct SettingsEditorSearchTarget: ViewModifier {
    let label: String?

    func body(content: Content) -> some View {
        if let label {
            content.settingsSearchTarget(label: label)
        } else {
            content
        }
    }
}

private struct SavedSafetyLimits {
    let pump: PumpSettings
    let preferences: Preferences
    let maxCarbs: Decimal
}

extension Settings {
    struct SafetyLimitsView: View {
        let resolver: Resolver
        @State private var values: SavedSafetyLimits?

        var body: some View {
            SettingsPage {
                Section {
                    SettingsEditorLink(
                        title: "Suspension Threshold",
                        screen: .unitsAndLimits,
                        setting: String(localized: "Minimum Safety Threshold"),
                        searchLabel: String(localized: "Suspension Threshold")
                    )
                } header: {
                    Text("Glucose").textCase(nil)
                }
                .settingsCard()

                Section {
                    SettingsEditorLink(
                        title: "Basal Rate",
                        screen: .unitsAndLimits,
                        setting: String(localized: "Maximum Basal Rate"),
                        value: values.map { Text("\($0.pump.maxBasal.formatted()) U/hr") },
                        searchLabel: String(localized: "Basal Rate")
                    )
                    SettingsEditorLink(
                        title: "Bolus",
                        screen: .unitsAndLimits,
                        setting: String(localized: "Maximum Bolus"),
                        value: values.map { Text("\($0.pump.maxBolus.formatted()) U") },
                        searchLabel: String(localized: "Bolus")
                    )
                    SettingsEditorLink(
                        title: "Insulin on Board (IOB)",
                        screen: .unitsAndLimits,
                        setting: String(localized: "Maximum Insulin on Board (IOB)", comment: "Max IOB"),
                        value: values.map { Text("\($0.preferences.maxIOB.formatted()) U") },
                        searchLabel: String(localized: "Insulin on Board (IOB)")
                    )
                } header: {
                    Text("Insulin").textCase(nil)
                }
                .settingsCard()

                Section {
                    SettingsEditorLink(
                        title: "Temporary Basal Rate",
                        screen: .algorithmAdvancedSettings,
                        setting: String(localized: "Max Daily Safety Multiplier", comment: "Max Daily Safety Multiplier"),
                        searchLabel: String(localized: "Temporary Basal Rate")
                    )
                    SettingsEditorLink(
                        title: "Auto Bolus",
                        screen: .smbSettings,
                        setting: String(localized: "Max SMB Basal Minutes"),
                        value: values.map { Text("\($0.preferences.maxSMBBasalMinutes.formatted()) basal min") },
                        searchLabel: String(localized: "Auto Bolus")
                    )
                    SettingsEditorLink(
                        title: "Auto Bolus - UAM",
                        screen: .smbSettings,
                        setting: String(localized: "Max UAM Basal Minutes"),
                        value: values.map { Text("\($0.preferences.maxUAMSMBBasalMinutes.formatted()) basal min") },
                        searchLabel: String(localized: "Auto Bolus - UAM")
                    )
                } header: {
                    Text("Automated Insulin").textCase(nil)
                }
                .settingsCard()

                Section {
                    SettingsEditorLink(
                        title: "ISF Strength Increase",
                        screen: .autosensSettings,
                        setting: String(localized: "Autosens Max", comment: "Autosens Max"),
                        searchLabel: String(localized: "ISF Strength Increase")
                    )
                    SettingsEditorLink(
                        title: "ISF Strength Decrease",
                        screen: .autosensSettings,
                        setting: String(localized: "Autosens Min", comment: "Autosens Min"),
                        searchLabel: String(localized: "ISF Strength Decrease")
                    )
                }
                .settingsCard()

                Section {
                    SettingsEditorLink(
                        title: "Carb Entry",
                        screen: .mealSettings,
                        setting: String(localized: "Max Carbs"),
                        value: values.map { Text("\($0.maxCarbs.formatted()) g") },
                        searchLabel: String(localized: "Carb Entry")
                    )
                    SettingsEditorLink(
                        title: "Carbs on Board (COB)",
                        screen: .unitsAndLimits,
                        setting: String(localized: "Maximum Carbs on Board (COB)", comment: "Max COB"),
                        value: values.map { Text("\($0.preferences.maxCOB.formatted()) g") },
                        searchLabel: String(localized: "Carbs on Board (COB)")
                    )
                } header: {
                    Text("Carbs").textCase(nil)
                }
                .settingsCard()
            }
            .navigationTitle("Safety Limits")
            .settingsHighlightScroll()
            .onAppear {
                if let manager = resolver.resolve(SettingsManager.self) {
                    values = SavedSafetyLimits(
                        pump: manager.pumpSettings,
                        preferences: manager.preferences,
                        maxCarbs: manager.settings.maxCarbs
                    )
                }
            }
        }
    }

    struct BolusDeliveryView: BaseView {
        let resolver: Resolver
        @StateObject var state = SMBSettings.StateModel()

        var body: some View {
            SettingsPage {
                Section {
                    Toggle("Always Allow Auto Boluses", isOn: $state.enableSMBAlways)
                        .settingsSearchTarget(label: String(localized: "Always Allow Auto Boluses"))
                    if !state.enableSMBAlways {
                        Toggle("When There Are COB", isOn: $state.enableSMBWithCOB)
                            .settingsSearchTarget(label: String(localized: "When There Are COB"))
                        Toggle("For 6 hrs After Carb Entry", isOn: $state.enableSMBAfterCarbs)
                            .settingsSearchTarget(label: String(localized: "For 6 hrs After Carb Entry"))
                        SettingsEditorLink(
                            title: "When Glucose is Above",
                            screen: .smbSettings,
                            setting: String(localized: "Enable SMB With High Glucose", comment: "Enable SMB With High Glucose"),
                            searchLabel: String(localized: "When Glucose is Above")
                        )
                    }
                } header: {
                    Text("Auto Bolus").textCase(nil)
                } footer: {
                    Text("Choose when Auto Boluses are allowed.")
                }
                .settingsCard()

                Section {
                    SettingsEditorLink(
                        title: "Delivery Ratio",
                        screen: .algorithmAdvancedSettings,
                        setting: String(localized: "SMB Delivery Ratio", comment: "SMB Delivery Ratio"),
                        searchLabel: String(localized: "Delivery Ratio")
                    )
                } footer: {
                    Text("Choose what percentage of your calculated insulin needs can be delivered as an Auto Bolus.")
                }
                .settingsCard()

                Section {
                    SettingsEditorLink(
                        title: "Delivery Ratio",
                        screen: .bolusCalculatorConfig,
                        setting: String(localized: "Recommended Bolus Percentage"),
                        searchLabel: String(localized: "Manual Bolus Delivery Ratio")
                    )
                    SettingsEditorLink(
                        title: "Slow",
                        screen: .bolusCalculatorConfig,
                        setting: String(localized: "Enable Reduced Bolus Option"),
                        searchLabel: String(localized: "Slow")
                    )
                    SettingsUpcomingRow("Fast")
                } header: {
                    Text("Manual Bolus").textCase(nil)
                } footer: {
                    Text(
                        "Choose what percentage of your calculated insulin needs can be recommended as a bolus. Optionally adjust the percentage for slow or fast absorbing carb entries."
                    )
                }
                .settingsCard()

                Section {
                    SettingsEditorLink(
                        title: "Add Scheduled Basal Upfront",
                        screen: .bolusCalculatorConfig,
                        setting: String(localized: "Enable Super Bolus Option"),
                        searchLabel: String(localized: "Add Scheduled Basal Upfront")
                    )
                } footer: {
                    Text("Choose to add a percentage of your scheduled basal to boluses for fast absorbing carbs.")
                }
                .settingsCard()

                Section {
                    NavigationLink("SMB Settings", value: Screen.smbSettings)
                }
                .settingsCard()
            }
            .onAppear(perform: configureView)
            .navigationTitle("Bolus Delivery")
            .settingsHighlightScroll()
        }
    }

    struct AdvancedView: View {
        var body: some View {
            SettingsPage {
                Section {
                    SettingsEditorLink(
                        title: "Insulin Peak Time",
                        screen: .algorithmAdvancedSettings,
                        setting: String(localized: "Use Custom Peak Time", comment: "Use Custom Peak Time"),
                        searchLabel: String(localized: "Insulin Peak Time")
                    )
                } header: {
                    Text("Insulin").textCase(nil)
                } footer: {
                    Text("How long it takes for your insulin to reach its strongest effect.")
                }
                .settingsCard()

                Section {
                    SettingsEditorLink(
                        title: "Duration of Insulin Action",
                        screen: .algorithmAdvancedSettings,
                        setting: String(localized: "Duration of Insulin Action", comment: "Duration of Insulin Action"),
                        searchLabel: String(localized: "Duration of Insulin Action")
                    )
                } footer: {
                    Text("How long Trio should consider delivered insulin active in your body.")
                }
                .settingsCard()

                Section {
                    SettingsEditorLink(
                        title: "Auto Bolus Interval",
                        screen: .algorithmAdvancedSettings,
                        setting: String(localized: "SMB Interval", comment: "SMB Interval"),
                        searchLabel: String(localized: "Auto Bolus Interval")
                    )
                } footer: {
                    Text("The minimum time required between Auto Boluses.")
                }
                .settingsCard()

                Section {
                    SettingsEditorLink(
                        title: "Min Absorption Rate",
                        screen: .algorithmAdvancedSettings,
                        setting: String(localized: "Min 5m Carb Impact", comment: "Min 5m Carb Impact"),
                        searchLabel: String(localized: "Min Absorption Rate")
                    )
                } header: {
                    Text("Carbs").textCase(nil)
                } footer: {
                    Text(
                        "The parameter used to calculate the assumed minimum rate of carb absorption, even when glucose readings show no sign of absorption."
                    )
                }
                .settingsCard()

                Section {
                    SettingsEditorLink(
                        title: "Min Absorption Estimate",
                        screen: .algorithmAdvancedSettings,
                        setting: String(localized: "Remaining Carbs Percentage", comment: "Remaining Carbs Percentage"),
                        searchLabel: String(localized: "Min Absorption Estimate")
                    )
                    SettingsEditorLink(
                        title: "Max Addition to Estimate",
                        screen: .algorithmAdvancedSettings,
                        setting: String(localized: "Remaining Carbs Cap", comment: "Remaining Carbs Cap"),
                        searchLabel: String(localized: "Max Addition to Estimate")
                    )
                    SettingsEditorLink(
                        title: "Max Absorption Duration",
                        screen: .mealSettings,
                        setting: String(localized: "Max Meal Absorption Time"),
                        searchLabel: String(localized: "Max Absorption Duration")
                    )
                }
                .settingsCard()

                Section {
                    NavigationLink("Target Behavior", value: Screen.targetBehavior)
                    NavigationLink("Meal Settings", value: Screen.mealSettings)
                    NavigationLink("Additionals", value: Screen.algorithmAdvancedSettings)
                }
                .settingsCard()
            }
            .navigationTitle("Advanced")
            .settingsHighlightScroll()
        }
    }
}
