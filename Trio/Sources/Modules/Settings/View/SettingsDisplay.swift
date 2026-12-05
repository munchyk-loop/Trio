import SwiftUI
import Swinject

extension Settings {
    struct GraphView: BaseView {
        let resolver: Resolver
        @StateObject var state = UserInterfaceSettings.StateModel()
        @AppStorage(MainChartHelper.Config.viewSpanKey) private var viewSpan = MainChartHelper.Config.defaultVisibleSeconds

        var body: some View {
            SettingsScreen("Graph") {
                SettingsGroup(
                    title: "Display",
                    description: "The width of the graph. Double-tap the graph to easily cycle through the view span options.",
                    help: .init(
                        title: "View Span",
                        detail: "Set the preferred time span. Double-tap the graph to cycle through the preset time spans."
                    )
                ) {
                    SettingsWheelRow(
                        title: "View Span", selection: $viewSpan, choices: MainChartHelper.Config.zoomPresets,
                        label: { String(localized: "\(Int($0 / 3600)) hr") }
                    )
                }
                SettingsGroup {
                    SettingsWheelRow(
                        title: "Grid Lines",
                        selection: gridLines,
                        choices: GridLines.allCases,
                        label: { $0.rawValue.localized }
                    )
                }
                SettingsGroup(
                    title: "Glucose",
                    description: "Set the glucose range used for Range Grid Lines, Color Style, and Statistics. This range is not used to calculate insulin dosing.",
                    help: .init(
                        title: "Range",
                        detail: "This range controls how glucose is displayed. It is separate from your therapy targets."
                    )
                ) {
                    GraphRangeRow(low: state.low, high: state.high, units: state.units) { low, high in
                        if low > state.high {
                            state.high = high
                            state.low = low
                        } else {
                            state.low = low
                            state.high = high
                        }
                    }
                    SettingsToggleRow("Range Grid Lines", isOn: $state.rulerMarks)
                }
                SettingsGroup(
                    description: "Choose how glucose readings are colored on graphs and Live Activities.",
                    help: .init(
                        title: "Color Style",
                        detail: "Select how the graph distinguishes readings in and out of the glucose range."
                    )
                ) {
                    SettingsWheelRow(
                        title: "Color Style",
                        selection: $state.glucoseColorScheme,
                        choices: GlucoseColorScheme.allCases,
                        label: \.displayName
                    )
                }
                SettingsGroup(
                    description: "Choose how glucose forecasts are displayed on graphs.",
                    help: .init(
                        title: "Forecast Style",
                        detail: "Choose whether to show the forecast as a range or as individual lines."
                    )
                ) {
                    SettingsWheelRow(
                        title: "Forecast Style",
                        selection: $state.forecastDisplayType,
                        choices: ForecastDisplayType.allCases,
                        label: \.displayName
                    )
                }
                SettingsGroup(
                    title: "Insulin",
                    description: "Hide unit labels for boluses below a set size to help reduce graph clutter.",
                    help: .init(
                        title: "Bolus Label Threshold",
                        detail: "Boluses below the selected amount remain on the graph without a value label."
                    )
                ) {
                    SettingsWheelRow(
                        title: "Bolus Label Threshold",
                        selection: $state.bolusDisplayThreshold,
                        choices: BolusDisplayThreshold.allCases,
                        label: \.displayName
                    )
                }
            }
            .onAppear {
                configureView()
                state.refreshDisplayRange()
            }
        }

        private var gridLines: Binding<GridLines> {
            Binding(
                get: { GridLines(horizontal: state.yGridLines, vertical: state.xGridLines) },
                set: {
                    state.xGridLines = $0.vertical
                    state.yGridLines = $0.horizontal
                }
            )
        }
    }

    struct StatisticsBarView: BaseView {
        let resolver: Resolver
        @StateObject var state = UserInterfaceSettings.StateModel()

        var body: some View {
            SettingsScreen("Statistics Bar") {
                SettingsGroup {
                    SettingsWheelRow(
                        title: "Display Options",
                        selection: $state.homeStatsPanelFace,
                        choices: HomeStatsPanelFace.allCases,
                        label: \.displayName
                    )
                    SettingsWheelRow(
                        title: "Time Span",
                        selection: $state.homeStatsPanelRange,
                        choices: HomeStatsPanelRange.allCases,
                        label: \.displayName
                    )
                }
            }
            .onAppear(perform: configureView)
        }
    }
}

private struct GraphRangeRow: View {
    let low: Decimal
    let high: Decimal
    let units: GlucoseUnits
    let commit: (Decimal, Decimal) -> Void

    @State private var expanded = false
    @State private var draftLow: Decimal = 0
    @State private var draftHigh: Decimal = 0

    var body: some View {
        let provider = PickerSettingsProvider.shared
        DisclosureGroup(isExpanded: $expanded) {
            ViewThatFits(in: .horizontal) {
                HStack {
                    lowWheel(provider)
                    highWheel(provider)
                }
                VStack {
                    lowWheel(provider)
                    highWheel(provider)
                }
            }
            Button("Apply") {
                commit(draftLow, draftHigh)
                expanded = false
            }
            .disabled(draftLow > draftHigh)
        } label: {
            SettingsField(
                title: "Range",
                value: "\(low.formatted(for: units)) – \(high.formatted(withUnits: units))",
                valueColor: Color.tabBar
            )
        }
        .settingsAnchor("Range")
        .onChange(of: expanded) { _, isExpanded in
            if isExpanded {
                draftLow = low
                draftHigh = high
            }
        }
    }

    private func lowWheel(_ provider: PickerSettingsProvider) -> some View {
        wheel("Low", value: $draftLow, choices: provider.generatePickerValues(from: provider.settings.low, units: units))
    }

    private func highWheel(_ provider: PickerSettingsProvider) -> some View {
        wheel("High", value: $draftHigh, choices: provider.generatePickerValues(from: provider.settings.high, units: units))
    }

    private func wheel(_ title: String, value: Binding<Decimal>, choices: [Decimal]) -> some View {
        VStack {
            Text(title.localized).foregroundStyle(.secondary)
            Picker(title.localized, selection: value) {
                ForEach(choices, id: \.self) { Text($0.formatted(withUnits: units)).tag($0) }
                if !choices.contains(value.wrappedValue) {
                    Text(value.wrappedValue.formatted(withUnits: units)).tag(value.wrappedValue)
                }
            }
            .labelsHidden()
            .pickerStyle(.wheel)
        }
    }
}

private enum GridLines: String, CaseIterable, Identifiable {
    case none = "None"
    case horizontalOnly = "Horizontal"
    case verticalOnly = "Vertical"
    case both = "Horizontal & Vertical"

    var id: Self { self }

    init(horizontal: Bool, vertical: Bool) {
        switch (horizontal, vertical) {
        case (true, true): self = .both
        case (true, false): self = .horizontalOnly
        case (false, true): self = .verticalOnly
        case (false, false): self = .none
        }
    }

    var horizontal: Bool { self == .horizontalOnly || self == .both }
    var vertical: Bool { self == .verticalOnly || self == .both }
}
