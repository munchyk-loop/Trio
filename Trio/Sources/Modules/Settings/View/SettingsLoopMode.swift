import SwiftUI

extension Settings {
    struct LoopModeControl: View {
        let mode: DosingMode
        let canChangeMode: Bool
        let select: (DosingMode) -> Void

        @State private var showMenu = false
        @State private var showInfo = false
        @State private var presentInfoAfterMenu = false

        var body: some View {
            Button {
                showMenu = true
            } label: {
                Label {
                    Text(mode.settingsShortName)
                } icon: {
                    Image(systemName: mode.settingsSymbol)
                        .foregroundStyle(mode.settingsColor)
                }
                .accessibilityLabel(Text("Loop Mode"))
                .accessibilityValue(Text(mode.settingsName))
            }
            .popover(isPresented: $showMenu, arrowEdge: .top) {
                VStack(alignment: .leading, spacing: 12) {
                    LoopModeOptions(selection: mode, canChangeMode: canChangeMode) { choice in
                        select(choice)
                        showMenu = false
                    }
                    Divider()
                    Button("More Info", systemImage: "info.circle") {
                        presentInfoAfterMenu = true
                        showMenu = false
                    }
                }
                .padding()
                .presentationCompactAdaptation(.popover)
                .onDisappear {
                    if presentInfoAfterMenu {
                        presentInfoAfterMenu = false
                        showInfo = true
                    }
                }
            }
            .sheet(isPresented: $showInfo) {
                LoopModeInfoView(mode: mode, canChangeMode: canChangeMode, select: select)
            }
        }
    }

    struct LoopModeInfoView: View {
        let mode: DosingMode
        let canChangeMode: Bool
        let select: (DosingMode) -> Void

        @Environment(\.dismiss) private var dismiss
        @State private var pending: DosingMode?

        var body: some View {
            NavigationStack {
                SettingsPage {
                    Section {
                        LoopModeOptions(selection: pending ?? mode, canChangeMode: canChangeMode) {
                            pending = $0
                        }
                        if !canChangeMode {
                            Text("Add a CGM and pump to enable automated insulin delivery")
                                .foregroundStyle(.secondary)
                        }
                    }
                    .settingsCard()

                    Section {
                        Text(
                            "Trio analyzes your glucose every 5 minutes to determine how insulin delivery should adjust in each moment. Choose which adjustments Trio can make automatically. All Loop Modes require an active CGM and insulin pump."
                        )
                    } header: {
                        Text("Loop Modes").textCase(nil)
                    }
                    .settingsCard()

                    ForEach(DosingMode.settingsOptions) { choice in
                        Section {
                            Text(choice.settingsDescription)
                        } header: {
                            Label(choice.settingsName, systemImage: choice.settingsSymbol).textCase(nil)
                        }
                        .settingsCard()
                    }
                }
                .navigationTitle("Loop Mode")
                .toolbar {
                    ToolbarItem(placement: .confirmationAction) {
                        Button {
                            if let pending, canChangeMode {
                                select(pending)
                            }
                            dismiss()
                        } label: {
                            Image(systemName: "checkmark")
                        }
                        .accessibilityLabel(Text("Done"))
                    }
                }
            }
        }
    }
}

private struct LoopModeOptions: View {
    let selection: DosingMode
    let canChangeMode: Bool
    let select: (DosingMode) -> Void

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    var body: some View {
        let layout = dynamicTypeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: 5))
            : AnyLayout(HStackLayout(spacing: 6))
        layout {
            ForEach(DosingMode.settingsOptions) { choice in
                Button {
                    select(choice)
                } label: {
                    VStack(spacing: 6) {
                        Image(systemName: choice.settingsSymbol)
                            .font(.title2)
                            .accessibilityHidden(true)
                        Text(choice.settingsShortName)
                            .font(.subheadline)
                    }
                    .padding(8)
                    .frame(minWidth: 62, minHeight: 44)
                    .foregroundStyle(choice == selection ? choice.settingsColor : .primary)
                    .background(
                        choice == selection ? choice.settingsColor.opacity(0.16) : .clear,
                        in: RoundedRectangle(cornerRadius: 12)
                    )
                }
                .buttonStyle(.plain)
                .accessibilityLabel(Text(choice.settingsName))
                .accessibilityAddTraits(choice == selection ? .isSelected : [])
                .disabled(!canChangeMode)
            }
        }
    }
}

private extension DosingMode {
    static var settingsOptions: [Self] { [.closed, .lowGlucoseSuspend, .open] }

    var settingsName: String {
        self == .lowGlucoseSuspend ? String(localized: "Partial Loop") : displayName
    }

    var settingsShortName: String {
        switch self {
        case .closed: return String(localized: "Closed")
        case .lowGlucoseSuspend: return String(localized: "Partial")
        case .open: return String(localized: "Open")
        case .basalTesting: return displayName
        }
    }

    var settingsSymbol: String {
        switch self {
        case .closed: return "circle"
        case .open: return "circle.dotted"
        case .lowGlucoseSuspend: return "circle.dashed"
        case .basalTesting: return icon
        }
    }

    var settingsColor: Color {
        switch self {
        case .closed, .lowGlucoseSuspend: return .green
        case .open: return .red
        case .basalTesting: return .orange
        }
    }

    var settingsDescription: String {
        switch self {
        case .closed:
            return String(localized: "Full Automation: Trio will reduce or pause basal delivery to help prevent low glucose and increase insulin delivery to correct high glucose.")
        case .lowGlucoseSuspend:
            return String(localized: """
            Safety-Only Automation: Trio will reduce or pause basal delivery to help prevent low glucose. Trio won’t increase insulin delivery to correct high glucose.

            *When appropriate, Trio may make up for insulin withheld during reduced or paused basal delivery. It will never make up for more than the amount withheld.
            """)
        case .open:
            return String(localized: "No Automation: Trio won’t adjust any insulin delivery, even to help prevent low glucose.")
        case .basalTesting:
            return description
        }
    }
}
