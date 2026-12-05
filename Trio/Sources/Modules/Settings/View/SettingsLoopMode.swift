import SwiftUI

extension Settings {
    struct LoopModeControl: View {
        let mode: DosingMode
        let canChangeMode: Bool
        @Binding var isPresented: Bool
        let open: () -> Void
        let select: (DosingMode) -> Void
        let moreInfo: () -> Void

        @State private var openInfoAfterDismissal = false

        var body: some View {
            Button(action: open) {
                HStack(spacing: 6) {
                    LoopModeMark(mode: mode, size: 17)
                        .foregroundStyle(mode.settingsColor)
                    Text(mode.settingsShortName)
                }
                .foregroundStyle(.primary)
            }
            .tint(.primary)
            .accessibilityLabel("Loop Mode")
            .accessibilityValue(mode.settingsName)
            .popover(isPresented: $isPresented, arrowEdge: .top) {
                VStack(alignment: .leading) {
                    LoopModeOptions(mode: mode, expanded: false, select: select)
                        .disabled(!canChangeMode)
                    Divider()
                    Button("More Info", systemImage: "info.circle") {
                        openInfoAfterDismissal = true
                        isPresented = false
                    }
                    .foregroundStyle(.primary)
                    .padding(.horizontal, 8)
                    .frame(minHeight: 36)
                }
                .frame(idealWidth: 220)
                .padding(12)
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
        @Environment(\.colorScheme) private var colorScheme
        @Environment(AppState.self) private var appState
        @State private var pending: DosingMode?

        var body: some View {
            NavigationStack {
                ScrollView {
                    VStack(alignment: .leading, spacing: 32) {
                        modeChoices
                        VStack(alignment: .leading, spacing: 16) {
                            VStack(alignment: .leading, spacing: 8) {
                                Text("Loop Modes")
                                    .font(.headline)
                                    .accessibilityAddTraits(.isHeader)
                                Text(
                                    "Trio analyzes your glucose every 5 minutes to determine how insulin delivery should adjust in each moment. Choose which adjustments Trio can make automatically. All Loop Modes require an active CGM and insulin pump."
                                )
                                .foregroundStyle(.secondary)
                            }
                            ForEach(DosingMode.settingsOptions) { option in
                                Divider()
                                VStack(alignment: .leading, spacing: 8) {
                                    HStack(spacing: 8) {
                                        LoopModeMark(mode: option, size: 16)
                                            .foregroundStyle(option.settingsColor)
                                        Text(option.settingsName)
                                            .font(.headline)
                                            .accessibilityAddTraits(.isHeader)
                                    }
                                    Text(option.settingsDescription)
                                }
                                .foregroundStyle(.secondary)
                            }
                            if !canChangeMode {
                                Text("Add a CGM and pump to enable automated insulin delivery")
                                    .foregroundStyle(.secondary)
                            }
                        }
                        .padding(.horizontal, 12)
                    }
                    .padding(.horizontal, 20)
                    .padding(.vertical, 24)
                }
                .background(appState.trioBackgroundColor(for: colorScheme))
                .navigationTitle("Loop Mode")
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .confirmationAction) {
                        SettingsToolbarButton(action: .init(
                            symbol: "checkmark",
                            label: "Done",
                            prominent: pending != nil && pending != mode,
                            perform: finish
                        ))
                    }
                }
            }
            .presentationDetents([.large])
        }

        @ViewBuilder private var modeChoices: some View {
            let options = LoopModeOptions(mode: pending ?? mode, expanded: true) { pending = $0 }
                .disabled(!canChangeMode)
                .padding(8)

            if #available(iOS 26, *) {
                options.glassEffect(.regular, in: .rect(cornerRadius: 24))
            } else {
                options.background(.regularMaterial, in: .rect(cornerRadius: 24))
            }
        }

        private func finish() {
            if let pending, pending != mode, canChangeMode { select(pending) }
            dismiss()
        }
    }
}

private struct LoopModeOptions: View {
    let mode: DosingMode
    let expanded: Bool
    let select: (DosingMode) -> Void

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    var body: some View {
        let layout = dynamicTypeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(spacing: 6))
            : AnyLayout(HStackLayout(spacing: 6))
        layout {
            ForEach(DosingMode.settingsOptions) { option in
                let selected = option == mode
                let shape = RoundedRectangle(cornerRadius: expanded ? 17 : 12)
                Button {
                    select(option)
                } label: {
                    VStack(spacing: expanded ? 10 : 5) {
                        LoopModeMark(mode: option, size: expanded ? 34 : 18)
                        Text(expanded ? option.settingsName : option.settingsShortName)
                            .font(expanded ? .callout.weight(.semibold) : .caption.weight(.medium))
                            .multilineTextAlignment(.center)
                            .frame(maxWidth: expanded && !dynamicTypeSize.isAccessibilitySize ? 66 : nil)
                    }
                    .padding(.horizontal, 4)
                    .padding(.vertical, expanded ? 14 : 7)
                    .frame(maxWidth: .infinity, minHeight: expanded ? 110 : 52)
                    .foregroundStyle(selected ? option.settingsColor : .primary)
                    .background(selected ? option.settingsColor.opacity(0.14) : .clear, in: shape)
                    .overlay {
                        if selected { shape.strokeBorder(option.settingsColor.opacity(0.6)) }
                    }
                    .contentShape(shape)
                }
                .buttonStyle(.plain)
                .accessibilityLabel(option.settingsName)
                .accessibilityAddTraits(selected ? .isSelected : [])
            }
        }
    }
}

private struct LoopModeMark: View {
    let mode: DosingMode
    @ScaledMetric private var size: CGFloat

    init(mode: DosingMode, size: CGFloat) {
        self.mode = mode
        _size = ScaledMetric(wrappedValue: size, relativeTo: .body)
    }

    var body: some View {
        Group {
            if mode == .open {
                Circle()
                    .trim(from: 0, to: 0.75)
                    .stroke(style: StrokeStyle(lineWidth: size * 0.15, lineCap: .round))
                    .rotationEffect(.degrees(-45))
                    .padding(size * 0.1)
            } else {
                Image(systemName: mode == .lowGlucoseSuspend ? "circle.dashed" : mode.icon)
                    .font(.system(size: size, weight: .heavy))
            }
        }
        .frame(width: size, height: size)
        .accessibilityHidden(true)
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

    var settingsColor: Color { self == .open ? .loopRed : .loopGreen }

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
