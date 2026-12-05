import SwiftUI
import Swinject

extension Settings {
    struct GraphView: BaseView {
        let resolver: Resolver
        @StateObject var state = UserInterfaceSettings.StateModel()

        var body: some View {
            SettingsPage {
                Section {
                    SettingsUpcomingRow("View Span")
                } header: {
                    Text("Display").textCase(nil)
                } footer: {
                    Text("The width of the graph. Double-tap the graph to easily cycle through the view span options.")
                }
                .settingsCard()

                Section {
                    Picker("Grid Lines", selection: gridLines) {
                        ForEach(GridLines.allCases) { choice in
                            Text(choice.title).tag(choice)
                        }
                    }
                    .settingsSearchTarget(label: String(localized: "Grid Lines"))
                }
                .settingsCard()

                Section {
                    SettingsEditorLink(
                        title: "Range",
                        screen: .userInterfaceSettings,
                        setting: String(localized: "Low Threshold"),
                        value: Text("\(state.low.formatted(for: state.units)) – \(state.high.formatted(for: state.units)) \(state.units.rawValue)")
                    )
                    .settingsSearchTarget(label: String(localized: "Range"))
                    Toggle("Range Grid Lines", isOn: $state.rulerMarks)
                        .settingsSearchTarget(label: String(localized: "Range Grid Lines"))
                } header: {
                    Text("Glucose").textCase(nil)
                } footer: {
                    Text(
                        "Set the glucose range used for Range Grid Lines, Color Style, and Statistics. This range is not used to calculate insulin dosing."
                    )
                }
                .settingsCard()

                Section {
                    Picker("Color Style", selection: $state.glucoseColorScheme) {
                        ForEach(GlucoseColorScheme.allCases) { choice in
                            Text(choice.displayName).tag(choice)
                        }
                    }
                    .settingsSearchTarget(label: String(localized: "Color Style"))
                } footer: {
                    Text("Choose how glucose readings are colored on graphs and Live Activities.")
                }
                .settingsCard()

                Section {
                    Picker("Forecast Style", selection: $state.forecastDisplayType) {
                        ForEach(ForecastDisplayType.allCases) { choice in
                            Text(choice.displayName).tag(choice)
                        }
                    }
                    .settingsSearchTarget(label: String(localized: "Forecast Style"))
                } footer: {
                    Text("Choose how glucose forecasts are displayed on graphs.")
                }
                .settingsCard()

                Section {
                    Picker("Bolus Label Threshold", selection: $state.bolusDisplayThreshold) {
                        ForEach(BolusDisplayThreshold.allCases) { choice in
                            Text(choice.displayName).tag(choice)
                        }
                    }
                    .settingsSearchTarget(label: String(localized: "Bolus Label Threshold"))
                } header: {
                    Text("Insulin").textCase(nil)
                } footer: {
                    Text("Hide unit labels for boluses below a set size to help reduce graph clutter.")
                }
                .settingsCard()
            }
            .onAppear {
                configureView()
                state.refreshDisplayRange()
            }
            .navigationTitle("Graph")
            .settingsHighlightScroll()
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
            SettingsPage {
                Section {
                    Picker("Display Options", selection: $state.homeStatsPanelFace) {
                        ForEach(HomeStatsPanelFace.allCases) { choice in
                            Text(choice.displayName).tag(choice)
                        }
                    }
                    .settingsSearchTarget(label: String(localized: "Display Options"))
                    Picker("Time Span", selection: $state.homeStatsPanelRange) {
                        ForEach(HomeStatsPanelRange.allCases) { choice in
                            Text(choice.displayName).tag(choice)
                        }
                    }
                    .settingsSearchTarget(label: String(localized: "Time Span"))
                }
                .settingsCard()
            }
            .onAppear(perform: configureView)
            .navigationTitle("Statistics Bar")
            .settingsHighlightScroll()
        }
    }
}

private enum GridLines: String, CaseIterable, Identifiable {
    case none, horizontalOnly, verticalOnly, both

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

    var title: LocalizedStringKey {
        switch self {
        case .none: return "None"
        case .horizontalOnly: return "Horizontal"
        case .verticalOnly: return "Vertical"
        case .both: return "Horizontal & Vertical"
        }
    }
}
