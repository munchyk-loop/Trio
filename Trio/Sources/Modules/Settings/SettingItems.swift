import Foundation

struct SettingItem: Identifiable {
    let title: String
    let screen: Screen
    let path: [String]
    let aliases: [String]
    let scrollTarget: String?

    var id: String { (path + [title]).joined(separator: "/") }

    init(_ title: String, _ screen: Screen, _ path: [String] = [], aliases: [String] = [], scrollTarget: String? = nil) {
        self.title = title
        self.screen = screen
        self.path = path
        self.aliases = aliases
        self.scrollTarget = scrollTarget
    }

    var destination: SearchResultTarget {
        SearchResultTarget(screen: screen, scrollLabel: (scrollTarget ?? title).localized)
    }

    func matches(_ query: String) -> Bool {
        ([title] + aliases).contains { term in
            [term, term.localized, term.englishLocalized].contains {
                $0.range(of: query, options: [.caseInsensitive, .diacriticInsensitive], locale: .current) != nil
            }
        }
    }
}

enum SettingItems {
    private static let profile = ["Profile"]
    private static let language = ["Profile", "Language & Units"]
    private static let therapy = ["Therapy"]
    private static let limits = ["Safety Limits"]
    private static let devices = ["Devices"]
    private static let cgm = ["Devices", "CGM"]
    private static let pump = ["Devices", "Insulin Pump"]
    private static let algorithm = ["Algorithm"]
    private static let dynamic = ["Algorithm", "Dynamic ISF"]
    private static let bolus = ["Algorithm", "Bolus Delivery"]
    private static let advanced = ["Algorithm", "Advanced"]
    private static let notifications = ["Notifications"]
    private static let glucoseAlerts = ["Notifications", "Glucose Alerts"]
    private static let customize = ["Customize"]
    private static let graph = ["Customize", "Graph"]
    private static let stats = ["Customize", "Statistics Bar"]
    private static let services = ["Services"]
    private static let caregivers = ["Caregivers"]
    private static let support = ["Support"]

    static let items = [
        SettingItem("Loop Mode", .settings, aliases: ["Low Glucose Suspend", "Closed Loop", "Open Loop", "Partial Loop"]),
        SettingItem("Profile", .settingsProfile),
        SettingItem("Personal Information", .settingsPersonalInformation, profile, aliases: ["Body Profile"]),
        SettingItem("Name", .settingsPersonalInformation, profile + ["Personal Information"]),
        SettingItem(
            "Date of Birth",
            .settingsPersonalInformation,
            profile + ["Personal Information"],
            scrollTarget: "Unlock Body Profile"
        ),
        SettingItem(
            "Height",
            .settingsPersonalInformation,
            profile + ["Personal Information"],
            scrollTarget: "Unlock Body Profile"
        ),
        SettingItem(
            "Weight",
            .settingsPersonalInformation,
            profile + ["Personal Information"],
            scrollTarget: "Unlock Body Profile"
        ),
        SettingItem("Sex", .settingsPersonalInformation, profile + ["Personal Information"], scrollTarget: "Unlock Body Profile"),
        SettingItem("Language & Units", .settingsLanguageUnits, profile),
        SettingItem("App Language", .settingsLanguageUnits, language),
        SettingItem("Glucose", .settingsLanguageUnits, language, aliases: ["Glucose Units", "mg/dL", "mmol/L"]),
        SettingItem("eA1c/GMI", .settingsLanguageUnits, language, aliases: ["eA1c/GMI Display Unit"]),
        SettingItem(
            "TIR Bottom Threshold", .settingsLanguageUnits, language,
            aliases: [
                "TIR Lower Threshold",
                "Standard Lower Threshold",
                "Extended Lower Threshold",
                "Time in Range Type",
                "Time in Tight Range (TITR)",
                "Time in Normoglycemia (TING)"
            ]
        ),
        SettingItem("Statistics", .statistics, profile),
        SettingItem("Backup & Restore", .settingsBackupRestore, profile, aliases: ["Trio Backup", "iCloud Backup"]),
        SettingItem("Back Up Now", .settingsBackupRestore, profile + ["Backup & Restore"]),
        SettingItem("View Backups", .settingsBackupList, profile + ["Backup & Restore"]),
        SettingItem("Configuration", .settingsBackupConfiguration, profile + ["Backup & Restore"]),
        SettingItem("Export Backup File", .settingsBackupRestore, profile + ["Backup & Restore"]),
        SettingItem("Import Backup File", .settingsBackupRestore, profile + ["Backup & Restore"]),

        SettingItem("Therapy", .therapySettings, aliases: ["Therapy Settings"]),
        SettingItem("Targets", .targetsEditor, therapy, aliases: ["Glucose Targets"]),
        SettingItem("Basal Rates", .basalProfileEditor, therapy),
        SettingItem("Insulin Sensitivities", .isfEditor, therapy, aliases: ["ISF"]),
        SettingItem("Carb Ratios", .crEditor, therapy, aliases: ["CR"]),
        SettingItem("Carb Sensitivities", .settingsCarbSensitivity, therapy),

        SettingItem("Safety Limits", .settingsSafetyLimits, aliases: ["Units and Limits", "Delivery Limits"]),
        SettingItem("Suspension Threshold", .settingsSafetyLimits, limits, aliases: ["Minimum Safety Threshold"]),
        SettingItem("Basal Rate", .settingsSafetyLimits, limits, aliases: ["Max Basal", "Maximum Basal Rate"]),
        SettingItem("Bolus", .settingsSafetyLimits, limits, aliases: ["Max Bolus", "Maximum Bolus"]),
        SettingItem(
            "Insulin on Board (IOB)",
            .settingsSafetyLimits,
            limits,
            aliases: ["Max IOB", "Maximum Insulin on Board (IOB)"]
        ),
        SettingItem(
            "Temporary Basal Rate",
            .settingsSafetyLimits,
            limits,
            aliases: ["Basal Safety Multiplier", "Max Daily Safety Multiplier", "Current Basal Safety Multiplier"]
        ),
        SettingItem("Auto Bolus", .settingsSafetyLimits, limits, aliases: ["Max SMB Basal Minutes"]),
        SettingItem(
            "Auto Bolus - UAM",
            .settingsSafetyLimits,
            limits,
            aliases: ["Max UAM Basal Minutes", "Max UAM SMB Basal Minutes"]
        ),
        SettingItem("ISF Strength Increase", .settingsSafetyLimits, limits, aliases: ["Autosens", "Autosens Max"]),
        SettingItem("ISF Strength Decrease", .settingsSafetyLimits, limits, aliases: ["Autosens", "Autosens Min"]),
        SettingItem("Carb Entry", .settingsSafetyLimits, limits, aliases: ["Max Carbs"]),
        SettingItem("Carbs on Board (COB)", .settingsSafetyLimits, limits, aliases: ["Max COB", "Maximum Carbs on Board (COB)"]),

        SettingItem("Devices", .devices),
        SettingItem("CGM", .settingsCGM, devices, aliases: ["Continuous Glucose Monitor"]),
        SettingItem("Smooth CGM Readings", .settingsCGM, cgm, aliases: ["Smooth Glucose Value"]),
        SettingItem("Erratic CGM → Raise Target", .settingsCGM, cgm),
        SettingItem("Sudden Rise → Pause AB", .settingsCGM, cgm),
        SettingItem("Raise Target", .settingsCGM, cgm, aliases: ["Noisy CGM Target Increase", "Noisy CGM Target Multiplier"]),
        SettingItem("Rise Threshold", .settingsCGM, cgm, aliases: ["Max Allowed Glucose Rise for SMB", "Max Delta-BG Threshold"]),
        SettingItem("Insulin Pump", .settingsPump, devices),
        SettingItem("Type", .settingsPump, pump, aliases: ["Insulin Type"]),
        SettingItem("Concentration", .settingsPump, pump, aliases: ["Insulin Concentration"]),
        SettingItem("Auto Un-Suspend Pump", .settingsPump, pump, aliases: ["Unsuspend If No Temp"]),
        SettingItem("Site Tracker", .settingsComingSoon(String(localized: "Site Tracker")), devices),
        SettingItem(
            "Smart Watch",
            .watch,
            devices,
            aliases: [
                "Apple Watch",
                "Garmin",
                "Display on Watch",
                "Show Protein and Fat",
                "Confirm Bolus Faster",
                "Watch Complication"
            ]
        ),

        SettingItem("Algorithm", .algorithmSettings),
        SettingItem("Dynamic ISF", .settingsDynamicISF, algorithm, aliases: ["Dynamic Settings", "Dynamic Sensitivity"]),
        SettingItem("Adjustment Method", .settingsDynamicISF, dynamic + ["ISF Adjustment"], aliases: ["Sigmoid", "Logarithmic"]),
        SettingItem(
            "Adjustment Factor",
            .settingsDynamicISF,
            dynamic,
            aliases: ["Adjustment Factor (AF)", "Sigmoid Adjustment Factor"]
        ),
        SettingItem("Recent / Historical", .settingsDynamicISF, dynamic, aliases: ["Weighted Average of TDD"]),
        SettingItem(
            "Adjustment Method",
            .settingsDynamicISF,
            dynamic + ["Basal Adjustment"],
            aliases: ["Adjust Basal"],
            scrollTarget: "Basal Adjustment Method"
        ),
        SettingItem("Raise Target When Sensitive", .settingsDynamicISF, dynamic, aliases: ["Sensitivity Raises Target"]),
        SettingItem("Lower Target When Resistant", .settingsDynamicISF, dynamic, aliases: ["Resistance Lowers Target"]),
        SettingItem(
            "Bolus Delivery",
            .settingsBolusDelivery,
            algorithm,
            aliases: ["Super Micro Bolus (SMB)", "SMB Settings", "Bolus Calculator"]
        ),
        SettingItem("Always Allow Auto Boluses", .settingsBolusDelivery, bolus, aliases: ["Enable SMB Always"]),
        SettingItem("When There Are COB", .settingsBolusDelivery, bolus, aliases: ["Enable SMB With COB"]),
        SettingItem("For 6 hrs After Carb Entry", .settingsBolusDelivery, bolus, aliases: ["Enable SMB After Carbs"]),
        SettingItem(
            "When Glucose is Above",
            .settingsBolusDelivery,
            bolus,
            aliases: ["Enable SMB With High Glucose", "High Glucose Target"]
        ),
        SettingItem("Delivery Ratio", .settingsBolusDelivery, bolus + ["Auto Bolus"], aliases: ["SMB Delivery Ratio"]),
        SettingItem(
            "Delivery Ratio",
            .settingsBolusDelivery,
            bolus + ["Manual Bolus"],
            aliases: ["Recommended Bolus Percentage"],
            scrollTarget: "Manual Bolus Delivery Ratio"
        ),
        SettingItem(
            "Slow",
            .settingsBolusDelivery,
            bolus,
            aliases: ["Enable Reduced Bolus Option", "Reduced Bolus Factor", "Enable Reduced Bolus Factor"]
        ),
        SettingItem("Fast", .settingsBolusDelivery, bolus),
        SettingItem(
            "Add Scheduled Basal Upfront",
            .settingsBolusDelivery,
            bolus,
            aliases: ["Enable Super Bolus", "Enable Super Bolus Option", "Super Bolus Factor", "Super Bolus Percentage"]
        ),
        SettingItem("Advanced", .settingsAlgorithmAdvanced, algorithm, aliases: ["Additionals", "Meal Settings"]),
        SettingItem(
            "Insulin Peak Time",
            .settingsAlgorithmAdvanced,
            advanced,
            aliases: ["Use Custom Peak Time", "Set by Insulin Type"]
        ),
        SettingItem("Duration of Insulin Action", .settingsAlgorithmAdvanced, advanced, aliases: ["DIA"]),
        SettingItem("Auto Bolus Interval", .settingsAlgorithmAdvanced, advanced, aliases: ["SMB Interval"]),
        SettingItem(
            "Min Absorption Rate",
            .settingsAlgorithmAdvanced,
            advanced,
            aliases: ["Min 5m Carb Impact", "Min 5m Carbimpact"]
        ),
        SettingItem(
            "Min Absorption Estimate",
            .settingsAlgorithmAdvanced,
            advanced,
            aliases: ["Remaining Carbs Fraction", "Remaining Carbs Percentage"]
        ),
        SettingItem("Max Addition to Estimate", .settingsAlgorithmAdvanced, advanced, aliases: ["Remaining Carbs Cap"]),
        SettingItem("Max Absorption Duration", .settingsAlgorithmAdvanced, advanced, aliases: ["Max Meal Absorption Time"]),

        SettingItem("Notifications", .notificationSettings),
        SettingItem(
            "Permissions",
            .settingsNotificationPermissions,
            notifications,
            aliases: ["Manage iOS Preferences", "Open iOS Settings", "Critical Alerts", "Time Sensitive"]
        ),
        SettingItem(
            "System Alerts", .settingsSystemAlerts, notifications,
            aliases: [
                "Device Alarms",
                "Critical",
                "Time-Sensitive",
                "Normal",
                "Occlusion",
                "Pump Fault",
                "Hardware Fault",
                "Reservoir",
                "Battery",
                "Bolus Failed",
                "Pod",
                "Sensor Failure",
                "Sensor Stopped",
                "Calibration",
                "Signal Loss",
                "Device Expired",
                "Not Looping",
                "Urgent Alerts",
                "Standard Alerts"
            ]
        ),
        SettingItem(
            "Glucose Alerts", .settingsGlucoseAlerts, notifications,
            aliases: ["Glucose Alarms"]
        ),
        SettingItem("Urgent Low", .settingsGlucoseAlerts, glucoseAlerts, aliases: ["Urgent Low Glucose"]),
        SettingItem("Low", .settingsGlucoseAlerts, glucoseAlerts, aliases: ["Low Glucose"]),
        SettingItem("High", .settingsGlucoseAlerts, glucoseAlerts, aliases: ["High Glucose"]),
        SettingItem("Urgent Low Soon", .settingsGlucoseAlerts, glucoseAlerts, aliases: ["Forecasted Low Glucose"]),
        SettingItem("Falling Fast", .settingsGlucoseAlerts, glucoseAlerts),
        SettingItem("Sound or Vibrate", .settingsGlucoseAlerts, glucoseAlerts, aliases: ["Alert Sound", "Override Silence"]),
        SettingItem(
            "Schedule",
            .settingsGlucoseAlerts,
            glucoseAlerts,
            aliases: ["Day & Night Windows", "Day Starts", "Night Starts", "Day & Night"]
        ),
        SettingItem(
            "Live Activity",
            .liveActivitySettings,
            notifications,
            aliases: ["Enable Live Activity", "Lock Screen Widget Style", "Widget Configuration"]
        ),

        SettingItem("Customize", .featureSettings, aliases: ["Features", "User Interface", "Feature Settings"]),
        SettingItem("Icon", .iconConfig, customize, aliases: ["App Icons", "Trio Icon"]),
        SettingItem(
            "Appearance",
            .featureSettings,
            customize,
            aliases: ["Dark Mode", "Light Mode", "Dark Scheme", "Light Scheme", "Color Scheme Preference"]
        ),
        SettingItem(
            "Show Glucose In Icon Badge",
            .featureSettings,
            customize,
            aliases: ["Show Glucose App Badge", "Glucose App Badge"]
        ),
        SettingItem("Very Low Glucose Warning", .featureSettings, customize, aliases: ["Very Low Glucose Bolus Warning"]),
        SettingItem("Graph", .settingsGraph, customize),
        SettingItem("View Span", .settingsGraph, graph, aliases: ["Zoom", "Zoom Presets"]),
        SettingItem(
            "Grid Lines",
            .settingsGraph,
            graph,
            aliases: ["Show X-Axis Grid Lines", "Show Y-Axis Grid Lines", "X-Axis Interval Step"]
        ),
        SettingItem("Range", .settingsGraph, graph, aliases: ["Low Threshold", "High Threshold", "Glucose Display Range"]),
        SettingItem("Range Grid Lines", .settingsGraph, graph, aliases: ["Show Low and High Thresholds"]),
        SettingItem("Color Style", .settingsGraph, graph, aliases: ["Glucose Color Scheme"]),
        SettingItem("Forecast Style", .settingsGraph, graph, aliases: ["Forecast Display Type", "Cone", "Lines"]),
        SettingItem("Bolus Label Threshold", .settingsGraph, graph, aliases: ["Bolus Display Threshold"]),
        SettingItem("Statistics Bar", .settingsStatisticsBar, customize, aliases: ["Home Statistics"]),
        SettingItem("Display Options", .settingsStatisticsBar, stats, aliases: ["Home Statistics Panel"]),
        SettingItem("Time Span", .settingsStatisticsBar, stats, aliases: ["Home Statistics Range"]),

        SettingItem("Services", .serviceSettings),
        SettingItem("Apple Health", .healthkit, services),
        SettingItem(
            "Nightscout",
            .nighscoutConfig,
            services,
            aliases: [
                "Import Settings",
                "Backfill Glucose",
                "Nightscout Upload",
                "Nightscout Fetch & Remote Control",
                "Allow Uploading to Nightscout",
                "Allow Fetching From Nightscout",
                "Upload Glucose",
                "Upload CGM Sensor States"
            ]
        ),
        SettingItem("Tidepool", .tidepoolConfig, services),
        SettingItem("Glooko", .settingsComingSoon(String(localized: "Glooko")), services),
        SettingItem("Shortcuts", .shortcutsConfig, services, aliases: ["Allow Bolusing with Shortcuts"]),
        SettingItem("Caregivers", .settingsCaregivers),
        SettingItem("Remote Care", .settingsCaregivers, caregivers),
        SettingItem("Add New Caregiver", .settingsCaregivers, caregivers, aliases: ["Caregiver Pairing Code"]),
        SettingItem("Emergency Alert", .settingsCaregivers, caregivers),
        SettingItem("Support", .settingsSupport),
        SettingItem("Trio Discord", .settingsSupport, support),
        SettingItem("Trio Facebook", .settingsSupport, support),
        SettingItem("Trio Help Guide", .settingsSupport, support),
        SettingItem("App Logs", .settingsSupport, support),
        SettingItem("Report a Problem", .settingsSupport, support),
        SettingItem("Anonymized Sharing", .appDiagnostics, support, aliases: ["App Diagnostics", "Anonymized Data Sharing"]),
        SettingItem("About", .settingsAbout, ["App Info"], aliases: ["Version", "Branch", "Build", "Submodules", "Expiration"]),
        SettingItem("Release Notes", .settingsReleaseNotes, ["App Info"])
    ]

    static func filteredItems(searchText: String, healthDataAvailable: Bool) -> [SettingItem] {
        let query = searchText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !query.isEmpty else { return [] }
        return items.filter { item in
            (healthDataAvailable || item.screen != .healthkit) && item.matches(query)
        }
    }
}

extension String {
    func localizedString(locale: Locale = .current) -> String {
        if locale.identifier == "en",
           let path = Bundle.main.path(forResource: "en", ofType: "lproj"),
           let bundle = Bundle(path: path)
        {
            return NSLocalizedString(self, bundle: bundle, comment: "")
        }
        return NSLocalizedString(self, comment: "")
    }

    var localized: String { localizedString() }
    var englishLocalized: String { localizedString(locale: Locale(identifier: "en")) }
}
