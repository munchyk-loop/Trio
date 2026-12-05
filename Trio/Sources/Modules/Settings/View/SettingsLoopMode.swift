import SwiftUI

extension Settings {
    struct LoopModeControl: View {
        let mode: DosingMode
        let canChangeMode: Bool
        @Binding var isPresented: Bool
        let open: () -> Void
        let select: (DosingMode) -> Void
        let moreInfo: () -> Void

        @Environment(\.dynamicTypeSize) private var dynamicTypeSize
        @State private var openInfoAfterDismissal = false

        var body: some View {
            Button(action: open) {
                HStack {
                    Image(systemName: mode.settingsSymbol)
                        .foregroundStyle(mode == .open ? Color.loopRed : Color.loopGreen)
                    Text(mode.settingsShortName)
                }
            }
            .accessibilityLabel("Loop Mode")
            .accessibilityValue(mode.settingsName)
            .popover(isPresented: $isPresented, arrowEdge: .top) {
                VStack(alignment: .leading) {
                    let layout = dynamicTypeSize.isAccessibilitySize
                        ? AnyLayout(VStackLayout(alignment: .leading))
                        : AnyLayout(HStackLayout())
                    layout {
                        ForEach(DosingMode.settingsOptions) { option in
                            Button {
                                isPresented = false
                                select(option)
                            } label: {
                                Label(option.settingsShortName, systemImage: option.settingsSymbol)
                            }
                            .buttonStyle(.bordered)
                            .tint(option == mode ? Color.tabBar : .secondary)
                            .accessibilityAddTraits(option == mode ? .isSelected : [])
                            .disabled(!canChangeMode)
                        }
                    }
                    Divider()
                    Button("More Info", systemImage: "info.circle") {
                        openInfoAfterDismissal = true
                        isPresented = false
                    }
                }
                .padding()
                .presentationCompactAdaptation(.none)
                .onDisappear {
                    guard openInfoAfterDismissal else { return }
                    openInfoAfterDismissal = false
                    moreInfo()
                }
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
            SettingsScreen("Loop Mode", close: { dismiss() }, action: .done {
                if let pending, pending != mode, canChangeMode { select(pending) }
                dismiss()
            }) {
                SettingsGroup {
                    Picker("Loop Mode", selection: Binding(get: { pending ?? mode }, set: { pending = $0 })) {
                        ForEach(DosingMode.settingsOptions) { option in
                            Text(option.settingsShortName).tag(option)
                        }
                        if !DosingMode.settingsOptions.contains(mode) {
                            Text(mode.settingsShortName).tag(mode)
                        }
                    }
                    .pickerStyle(.segmented)
                    .disabled(!canChangeMode)
                }
                SettingsGroup(title: "Loop Modes") {
                    Text(
                        "Trio analyzes your glucose every 5 minutes to determine how insulin delivery should adjust in each moment. Choose which adjustments Trio can make automatically. All Loop Modes require an active CGM and insulin pump."
                    )
                    if !canChangeMode {
                        Text("Add a CGM and pump to enable automated insulin delivery")
                    }
                }
                ForEach(DosingMode.settingsOptions) { option in
                    Section {
                        Text(option.settingsDescription)
                    } header: {
                        Label(option.settingsName, systemImage: option.settingsSymbol)
                    }
                    .settingsCard()
                }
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
        case .closed: return icon
        case .lowGlucoseSuspend: return "circle.dotted"
        case .open: return icon
        case .basalTesting: return icon
        }
    }

    var settingsDescription: String {
        switch self {
        case .closed:
            return String(
                localized: "Full Automation: Trio will reduce or pause basal delivery to help prevent low glucose and increase insulin delivery to correct high glucose."
            )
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
