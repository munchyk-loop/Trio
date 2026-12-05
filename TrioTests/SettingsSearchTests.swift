import Testing
@testable import Trio

@Suite("Settings search") struct SettingsSearchTests {
    @Test("Previous setting names return the renamed row and its current screen", arguments: [
        ("Glucose Units", "Glucose", Screen.settingsLanguageUnits),
        ("Max IOB", "Insulin on Board (IOB)", Screen.settingsSafetyLimits),
        ("SMB Delivery Ratio", "Delivery Ratio", Screen.settingsBolusDelivery),
        ("Unsuspend If No Temp", "Auto Un-Suspend Pump", Screen.settingsPump),
        ("TIR Lower Threshold", "TIR Bottom Threshold", Screen.settingsLanguageUnits),
        ("Show Glucose App Badge", "Show Glucose In Icon Badge", Screen.featureSettings),
        ("Forecast Display Type", "Forecast Style", Screen.settingsGraph),
        ("SMB Interval", "Auto Bolus Interval", Screen.settingsAlgorithmAdvanced),
        ("Show X-Axis Grid Lines", "Grid Lines", Screen.settingsGraph),
        ("Bolus Display Threshold", "Bolus Label Threshold", Screen.settingsGraph),
        ("Device Alarms", "System Alerts", Screen.settingsSystemAlerts),
        ("Glucose Alarms", "Glucose Alerts", Screen.settingsGlucoseAlerts),
        ("Noisy CGM Target Multiplier", "Raise Target", Screen.settingsCGM),
        ("Max Allowed Glucose Rise for SMB", "Rise Threshold", Screen.settingsCGM),
        ("App Diagnostics", "Anonymized Sharing", Screen.appDiagnostics)
    ])  func legacyAlias(query: String, title: String, screen: Screen) {
        let matches = SettingItems.filteredItems(searchText: query, healthDataAvailable: true)
        #expect(matches.map(\.title) == [title])
        #expect(matches.map(\.screen) == [screen])
    }

    @Test("A direct match and several aliases produce a single result")  func resultsAreUnique() {
        let matches = SettingItems.filteredItems(searchText: "glucose app badge", healthDataAvailable: true)
        #expect(matches.map(\.title) == ["Show Glucose In Icon Badge"])
    }

    @Test("Search mirrors HealthKit availability")  func unavailableHealthKit() {
        #expect(SettingItems.filteredItems(searchText: "Apple Health", healthDataAvailable: false).isEmpty)
    }

    @Test("Legacy lower threshold option labels still resolve to Language & Units")  func searchLowerRangeThreshold() {
        for query in ["Standard", "Extended", "Time in Range Type", "TITR", "TING"] {
            let matches = SettingItems.filteredItems(searchText: query, healthDataAvailable: true)
            #expect(matches.contains {
                $0.destination == SearchResultTarget(screen: .settingsLanguageUnits, scrollLabel: "TIR Bottom Threshold")
            })
        }
    }

    @Test("Dynamic ISF resolves to its current screen")  func searchDynamicISF() {
        let results = SettingItems.filteredItems(searchText: "Dynamic ISF", healthDataAvailable: true)
        #expect(results.first?.screen == .settingsDynamicISF)
        #expect(results.first?.title == "Dynamic ISF")
    }

    @Test("Every search title and alias resolves to its own row")  func allSearchEntriesAreSearchable() {
        for item in SettingItems.items {
            #expect(!item.title.isEmpty)
            #expect(!item.destination.scrollLabel.isEmpty)
            for term in [item.title] + item.aliases {
                let matches = SettingItems.filteredItems(searchText: term, healthDataAvailable: true)
                #expect(matches.contains { $0.id == item.id }, "Missing result for \(term)")
            }
        }
    }

    @Test("Intentionally removed settings are absent from search", arguments: [
        "Therapy Profiles", "Basal Testing", "Calendar Events", "Skip Neutral Temps", "Quick-Pick Treatments",
        "Require Adjustments Confirmation", "Show Carbs Required Badge", "Snooze All Alarms"
    ])  func removedSettings(query: String) {
        #expect(SettingItems.filteredItems(searchText: query, healthDataAvailable: true).isEmpty)
    }

    @Test("SearchResultTarget is Hashable and equatable by value") func searchResultTargetHashable() {
        let a = SearchResultTarget(screen: .settingsDynamicISF, scrollLabel: "Dynamic ISF")
        let b = SearchResultTarget(screen: .settingsDynamicISF, scrollLabel: "Dynamic ISF")
        let c = SearchResultTarget(screen: .settingsDynamicISF, scrollLabel: "Adjust Basal")
        #expect(a == b)
        #expect(a != c)
        #expect(a.hashValue == b.hashValue)
    }

    @Test("SettingsSearchHighlight starts nil and accepts assignments")
    @MainActor func highlightStateTransitions() {
        let highlight = SettingsSearchHighlight()
        #expect(highlight.highlightedSetting == nil)

        highlight.highlightedSetting = "Dynamic ISF"
        #expect(highlight.highlightedSetting == "Dynamic ISF")

        highlight.highlightedSetting = nil
        #expect(highlight.highlightedSetting == nil)
    }

    @Test("SettingsSearchHighlight can be set and cleared in sequence")
    @MainActor func highlightSequentialUpdates() async {
        let highlight = SettingsSearchHighlight()

        highlight.highlightedSetting = "First Setting"
        #expect(highlight.highlightedSetting == "First Setting")

        highlight.highlightedSetting = "Second Setting"
        #expect(highlight.highlightedSetting == "Second Setting")

        highlight.highlightedSetting = nil
        #expect(highlight.highlightedSetting == nil)
    }
}
