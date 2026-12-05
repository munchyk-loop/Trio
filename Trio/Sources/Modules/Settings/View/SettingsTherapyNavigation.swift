import SwiftUI
import Swinject

@Observable final class SettingsValues {
    private let manager: SettingsManager
    private(set) var preferences: Preferences
    private(set) var settings: TrioSettings
    private(set) var pump: PumpSettings

    init(resolver: Resolver) {
        manager = resolver.resolve(SettingsManager.self)!
        preferences = manager.preferences
        settings = manager.settings
        pump = manager.pumpSettings
    }

    func refresh() {
        preferences = manager.preferences
        settings = manager.settings
        pump = manager.pumpSettings
    }

    func preference<Value>(_ key: WritableKeyPath<Preferences, Value>) -> Binding<Value> {
        Binding(get: { self.preferences[keyPath: key] }, set: { newValue in
            self.manager.preferences[keyPath: key] = newValue
            self.preferences = self.manager.preferences
        })
    }

    func setting<Value>(_ key: WritableKeyPath<TrioSettings, Value>) -> Binding<Value> {
        Binding(get: { self.settings[keyPath: key] }, set: { newValue in
            self.manager.settings[keyPath: key] = newValue
            self.settings = self.manager.settings
        })
    }
}

enum SettingsLimit: String, Hashable {
    case suspension
    case basal
    case bolus
    case iob
    case tempBasal
    case autoBolus
    case autoBolusUAM
    case isfIncrease
    case isfDecrease
    case carbEntry
    case cob

    var title: String {
        switch self {
        case .suspension: return "Suspension Threshold"
        case .basal: return "Basal Rate"
        case .bolus: return "Bolus"
        case .iob: return "Insulin on Board (IOB)"
        case .tempBasal: return "Temporary Basal Rate"
        case .autoBolus: return "Auto Bolus"
        case .autoBolusUAM: return "Auto Bolus - UAM"
        case .isfIncrease: return "ISF Strength Increase"
        case .isfDecrease: return "ISF Strength Decrease"
        case .carbEntry: return "Carb Entry"
        case .cob: return "Carbs on Board (COB)"
        }
    }

    var description: String {
        switch self {
        case .suspension: return "Increase the safety threshold used to suspend insulin delivery."
        case .basal: return "Largest basal rate allowed."
        case .bolus: return "Largest bolus of insulin allowed."
        case .iob: return "Maximum units of insulin allowed to be active."
        case .tempBasal: return "Limit automatically set temporary basal rates using the current and highest scheduled basal rates."
        case .autoBolus: return "Limit each Auto Bolus to a number of minutes of scheduled basal insulin."
        case .autoBolusUAM: return "Limit each Auto Bolus for unannounced meals to a number of minutes of scheduled basal insulin."
        case .isfIncrease: return "Limit how much Trio can increase insulin sensitivity factor strength."
        case .isfDecrease: return "Limit how much Trio can decrease insulin sensitivity factor strength."
        case .carbEntry: return "Maximum carbs allowed in a single entry."
        case .cob: return "Maximum amount of active carbs considered by the algorithm."
        }
    }
}

extension Settings {
    struct SafetyLimitsView: View {
        @State private var values: SettingsValues

        init(resolver: Resolver) {
            _values = State(initialValue: SettingsValues(resolver: resolver))
        }

        var body: some View {
            SettingsScreen("Safety Limits") {
                SettingsGroup(title: "Glucose") {
                    row(.suspension, values.preferences.threshold_setting.formatted(withUnits: values.settings.units))
                }
                SettingsGroup(title: "Insulin") {
                    row(.basal, String(localized: "\(values.pump.maxBasal.formatted()) U/hr"))
                    row(.bolus, String(localized: "\(values.pump.maxBolus.formatted()) U"))
                    row(.iob, String(localized: "\(values.preferences.maxIOB.formatted()) U"))
                }
                SettingsGroup(title: "Automated Insulin") {
                    row(.tempBasal)
                    row(.autoBolus, String(localized: "\(values.preferences.maxSMBBasalMinutes.formatted()) basal min"))
                    row(.autoBolusUAM, String(localized: "\(values.preferences.maxUAMSMBBasalMinutes.formatted()) basal min"))
                }
                SettingsGroup {
                    row(.isfIncrease, (values.preferences.autosensMax - 1).formatted(.percent.sign(strategy: .always())))
                    row(.isfDecrease, (values.preferences.autosensMin - 1).formatted(.percent.sign(strategy: .always())))
                }
                SettingsGroup(title: "Carbs") {
                    row(.carbEntry, String(localized: "\(values.settings.maxCarbs.formatted()) g"))
                    row(.cob, String(localized: "\(values.preferences.maxCOB.formatted()) g"))
                }
            }
            .onAppear { values.refresh() }
        }

        private func row(_ limit: SettingsLimit, _ value: String? = nil) -> some View {
            SettingsLinkRow(title: limit.title, destination: .settingsLimit(limit), value: value)
        }
    }

    struct SafetyLimitEditor: BaseView {
        let resolver: Resolver
        let limit: SettingsLimit
        @StateObject var state = UnitsLimitsSettings.StateModel()
        @State private var values: SettingsValues

        init(resolver: Resolver, limit: SettingsLimit) {
            self.resolver = resolver
            self.limit = limit
            _values = State(initialValue: SettingsValues(resolver: resolver))
        }

        var body: some View {
            SettingsScreen(limit.title) {
                SettingsGroup(
                    description: limit.description,
                    help: .init(title: limit.title, detail: help)
                ) {
                    fields
                }
                if limit == .basal, let warning = state.maxBasalProfileWarning {
                    SettingsNotice(description: warning, help: nil)
                }
            }
            .onAppear {
                configureView()
                values.refresh()
            }
            .onDisappear {
                if !state.isInitial, limit == .basal || limit == .bolus { state.saveIfChanged() }
            }
        }

        private var help: String {
            switch limit {
            case .suspension:
                return "Trio uses the higher of the threshold you set here and the threshold calculated from your glucose target."
            case .basal:
                return "Profiles with a basal rate above this limit cannot be activated. Check the warning below the setting before leaving."
            case .bolus:
                return "This setting limits a single manual bolus. Auto Boluses have separate limits."
            case .iob:
                return "Trio uses this limit when calculating additional automated insulin delivery above scheduled basal."
            case .tempBasal:
                return "The existing limits use the highest scheduled daily basal rate and the current scheduled basal rate as separate multipliers."
            default:
                return limit.description
            }
        }

        @ViewBuilder private var fields: some View {
            let picker = PickerSettingsProvider.shared.settings
            let units = values.settings.units
            switch limit {
            case .suspension:
                SettingsNumberRow(
                    title: limit.title,
                    selection: $state.threshold_setting,
                    setting: picker.threshold_setting,
                    units: units
                )
            case .basal:
                SettingsNumberRow(title: limit.title, selection: $state.maxBasal, setting: picker.maxBasal)
            case .bolus:
                SettingsNumberRow(title: limit.title, selection: $state.maxBolus, setting: picker.maxBolus)
            case .iob:
                SettingsNumberRow(title: limit.title, selection: $state.maxIOB, setting: picker.maxIOB)
            case .tempBasal:
                SettingsNumberRow(
                    title: "Max Daily Safety Multiplier",
                    selection: values.preference(\.maxDailySafetyMultiplier),
                    setting: picker.maxDailySafetyMultiplier,
                    suffix: "×",
                    searchTarget: limit.title
                )
                SettingsNumberRow(
                    title: "Current Basal Safety Multiplier",
                    selection: values.preference(\.currentBasalSafetyMultiplier),
                    setting: picker.currentBasalSafetyMultiplier,
                    suffix: "×"
                )
            case .autoBolus:
                SettingsNumberRow(
                    title: limit.title,
                    selection: values.preference(\.maxSMBBasalMinutes),
                    setting: picker.maxSMBBasalMinutes,
                    suffix: String(localized: "basal min")
                )
            case .autoBolusUAM:
                SettingsNumberRow(
                    title: limit.title,
                    selection: values.preference(\.maxUAMSMBBasalMinutes),
                    setting: picker.maxUAMSMBBasalMinutes,
                    suffix: String(localized: "basal min")
                )
            case .isfIncrease:
                isfWheel(values.preference(\.autosensMax), range: picker.autosensMax)
            case .isfDecrease:
                isfWheel(values.preference(\.autosensMin), range: picker.autosensMin)
            case .carbEntry:
                SettingsNumberRow(title: limit.title, selection: values.setting(\.maxCarbs), setting: picker.maxCarbs)
            case .cob:
                SettingsNumberRow(title: limit.title, selection: $state.maxCOB, setting: picker.maxCOB)
            }
        }

        private func isfWheel(_ value: Binding<Decimal>, range: PickerSetting) -> some View {
            SettingsWheelRow(
                title: limit.title,
                selection: value,
                choices: PickerSettingsProvider.shared.generatePickerValues(from: range, units: .mgdL),
                label: { ($0 - 1).formatted(.percent.sign(strategy: .always())) }
            )
        }
    }

    struct BolusDeliveryView: View {
        @State private var values: SettingsValues
        @AppStorage("settingsFastBolusRatioDraft") private var fastRatio = 0

        init(resolver: Resolver) {
            _values = State(initialValue: SettingsValues(resolver: resolver))
        }

        var body: some View {
            let prefs = values.preferences
            let picker = PickerSettingsProvider.shared.settings
            SettingsScreen("Bolus Delivery") {
                SettingsGroup(
                    title: "Auto Bolus",
                    description: "Choose when Auto Boluses are allowed.",
                    help: .init(
                        title: "Auto Bolus",
                        detail: "When Always Allow Auto Boluses is turned off, select the conditions that can allow an Auto Bolus. Existing safety limits still apply."
                    )
                ) {
                    SettingsToggleRow("Always Allow Auto Boluses", isOn: values.preference(\.enableSMBAlways))
                    if !prefs.enableSMBAlways {
                        SettingsToggleRow("When There Are COB", isOn: values.preference(\.enableSMBWithCOB))
                        SettingsToggleRow("For 6 hrs After Carb Entry", isOn: values.preference(\.enableSMBAfterCarbs))
                        SettingsWheelRow(
                            title: "When Glucose is Above",
                            selection: optionalGlucose,
                            choices: [nil] + PickerSettingsProvider.shared.generatePickerValues(
                                from: picker.enableSMB_high_bg_target, units: values.settings.units
                            ).map(Optional.some),
                            label: { $0?.formatted(withUnits: values.settings.units) ?? String(localized: "Off") }
                        )
                    }
                }
                SettingsGroup(
                    description: "Choose what percentage of your calculated insulin needs can be delivered as an Auto Bolus.",
                    help: .init(
                        title: "Auto Bolus Delivery Ratio",
                        detail: "The existing Auto Bolus limits can reduce the amount delivered below this ratio."
                    )
                ) {
                    SettingsNumberRow(
                        title: "Delivery Ratio",
                        selection: values.preference(\.smbDeliveryRatio),
                        setting: picker.smbDeliveryRatio
                    )
                }
                SettingsGroup(
                    title: "Manual Bolus",
                    description: "Choose what percentage of your calculated insulin needs can be recommended as a bolus. Optionally adjust the percentage for slow or fast absorbing carb entries.",
                    help: .init(
                        title: "Manual Bolus Delivery Ratio",
                        detail: "The Slow percentage adjusts the existing manual bolus recommendation. Fast is saved as a draft."
                    )
                ) {
                    SettingsNumberRow(
                        title: "Delivery Ratio",
                        selection: values.setting(\.overrideFactor),
                        setting: picker.overrideFactor,
                        searchTarget: "Manual Bolus Delivery Ratio"
                    )
                    optionalPercentage("Slow", enabled: \.fattyMeals, factor: \.fattyMealFactor, setting: picker.fattyMealFactor)
                    SettingsWheelRow(
                        title: "Fast",
                        selection: $fastRatio,
                        choices: Array(stride(from: 0, through: 150, by: 5)),
                        label: { $0 == 0 ? String(localized: "Off") : (Double($0) / 100).formatted(.percent) }
                    )
                }
                SettingsGroup(
                    description: "Choose to add a percentage of your scheduled basal to boluses for fast absorbing carbs.",
                    help: .init(
                        title: "Add Scheduled Basal Upfront",
                        detail: "This uses Trio’s existing Super Bolus option and only applies when that option is selected in the bolus calculator."
                    )
                ) {
                    optionalPercentage(
                        "Add Scheduled Basal Upfront",
                        enabled: \.sweetMeals,
                        factor: \.sweetMealFactor,
                        setting: picker.sweetMealFactor
                    )
                }
            }
            .onAppear { values.refresh() }
        }

        private var optionalGlucose: Binding<Decimal?> {
            Binding(get: {
                values.preferences.enableSMB_high_bg ? values.preferences.enableSMB_high_bg_target : nil
            }, set: { newValue in
                if let newValue { values.preference(\.enableSMB_high_bg_target).wrappedValue = newValue }
                values.preference(\.enableSMB_high_bg).wrappedValue = newValue != nil
            })
        }

        private func optionalPercentage(
            _ title: String,
            enabled: WritableKeyPath<TrioSettings, Bool>,
            factor: WritableKeyPath<TrioSettings, Decimal>,
            setting: PickerSetting
        ) -> some View {
            SettingsWheelRow(
                title: title,
                selection: Binding<Decimal?>(
                    get: { values.settings[keyPath: enabled] ? values.settings[keyPath: factor] : nil },
                    set: { newValue in
                        if let newValue { values.setting(factor).wrappedValue = newValue }
                        values.setting(enabled).wrappedValue = newValue != nil
                    }
                ),
                choices: [nil] + PickerSettingsProvider.shared.generatePickerValues(from: setting, units: .mgdL)
                    .map(Optional.some),
                label: { $0?.formatted(.percent) ?? String(localized: "Off") }
            )
        }
    }

    struct AdvancedView: BaseView {
        let resolver: Resolver
        @StateObject var state = AlgorithmAdvancedSettings.StateModel()
        @State private var values: SettingsValues
        @State private var showPeakTime = false

        init(resolver: Resolver) {
            self.resolver = resolver
            _values = State(initialValue: SettingsValues(resolver: resolver))
        }

        var body: some View {
            let picker = PickerSettingsProvider.shared.settings
            SettingsScreen("Advanced") {
                SettingsGroup(
                    title: "Insulin",
                    description: "How long it takes for your insulin to reach its strongest effect.",
                    help: .init(
                        title: "Insulin Peak Time",
                        detail: "Use the peak time for your selected insulin type or choose a custom peak time."
                    )
                ) {
                    DisclosureGroup(isExpanded: $showPeakTime) {
                        Toggle("Set by Insulin Type", isOn: Binding(
                            get: { !state.useCustomPeakTime }, set: { state.useCustomPeakTime = !$0 }
                        ))
                        if state.useCustomPeakTime {
                            let choices = PickerSettingsProvider.shared.generatePickerValues(
                                from: picker.insulinPeakTime,
                                units: .mgdL
                            )
                            Picker("Peak Time", selection: $state.insulinPeakTime) {
                                ForEach(choices, id: \.self) { Text("\($0.formatted()) min").tag($0) }
                                if !choices.contains(state.insulinPeakTime) {
                                    Text("\(state.insulinPeakTime.formatted()) min").tag(state.insulinPeakTime)
                                }
                            }
                            .pickerStyle(.wheel)
                            .labelsHidden()
                        }
                    } label: {
                        SettingsField(
                            title: "Insulin Peak Time",
                            value: state.useCustomPeakTime ? String(localized: "\(state.insulinPeakTime.formatted()) min")
                                : String(localized: "Set by Insulin Type"),
                            valueColor: Color.tabBar
                        )
                    }
                    .settingsAnchor("Insulin Peak Time")
                }
                numberGroup(
                    "Duration of Insulin Action",
                    "How long Trio should consider delivered insulin active in your body.",
                    $state.insulinActionCurve,
                    picker.dia
                )
                numberGroup(
                    "Auto Bolus Interval",
                    "The minimum time required between Auto Boluses.",
                    $state.smbInterval,
                    picker.smbInterval
                )
                numberGroup(
                    "Min Absorption Rate",
                    "The parameter used to calculate the assumed minimum rate of carb absorption, even when glucose readings show no sign of absorption.",
                    $state.min5mCarbimpact,
                    picker.min5mCarbimpact,
                    section: "Carbs",
                    suffix: values.settings.units.rawValue + "/5 min"
                )
                numberGroup(
                    "Min Absorption Estimate",
                    "Trio’s estimate of past and future carb absorption must reach this percentage of your carb entry amount. This helps ensure adequate insulin delivery, even when there is no sign of absorption.",
                    $state.remainingCarbsFraction,
                    picker.remainingCarbsFraction
                )
                numberGroup(
                    "Max Addition to Estimate",
                    "The maximum amount of carbs Trio can add to its future absorption estimate to help reach the Min Absorption Estimate percentage.",
                    $state.remainingCarbsCap,
                    picker.remainingCarbsCap
                )
                numberGroup(
                    "Max Absorption Duration",
                    "How long Trio can consider a carb entry to be absorbing.",
                    values.preference(\.maxMealAbsorptionTime),
                    picker.maxMealAbsorptionTime
                )
            }
            .onAppear {
                configureView()
                values.refresh()
            }
            .onDisappear { if !state.isInitial { state.saveIfChanged() } }
        }

        private func numberGroup(
            _ title: String, _ description: String, _ value: Binding<Decimal>, _ setting: PickerSetting,
            section: String? = nil, suffix: String? = nil
        ) -> some View {
            SettingsGroup(title: section, description: description, help: .init(title: title, detail: description)) {
                SettingsNumberRow(title: title, selection: value, setting: setting, units: values.settings.units, suffix: suffix)
            }
        }
    }
}
