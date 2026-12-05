import SwiftUI

extension Settings {
    struct LoopModeControl: View {
        let mode: DosingMode
        let open: () -> Void

        var body: some View {
            Button(action: open) {
                HStack(spacing: 8) {
                    LoopModeGlyph(mode: mode, tint: mode.settingsColor).frame(width: 21, height: 21)
                    Text(mode.settingsShortName)
                }
                .foregroundStyle(.primary)
                .padding(.horizontal, 15)
                .frame(minHeight: 44)
                .background(SettingsColors.chrome, in: Capsule())
                .overlay(Capsule().strokeBorder(SettingsColors.edge))
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Loop Mode")
            .accessibilityValue(mode.settingsName)
        }
    }

    struct LoopModeMenu: View {
        let mode: DosingMode
        let canChangeMode: Bool
        let select: (DosingMode) -> Void
        let moreInfo: () -> Void

        var body: some View {
            VStack(alignment: .leading, spacing: 11) {
                LoopModeOptions(selection: mode, fullLabels: false, canChangeMode: canChangeMode, select: select)
                Divider().padding(.horizontal, 9)
                Button(action: moreInfo) {
                    Label("More Info", systemImage: "info.circle")
                        .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .padding(.horizontal, 12)
            }
            .padding(10)
            .frame(idealWidth: 244)
            .fixedSize(horizontal: true, vertical: false)
            .background(SettingsColors.chrome, in: .rect(cornerRadius: 28))
            .overlay(RoundedRectangle(cornerRadius: 28).strokeBorder(SettingsColors.edge))
            .shadow(color: Color.black.opacity(0.24), radius: 18, y: 9)
        }
    }

    struct LoopModeInfoView: View {
        let mode: DosingMode
        let canChangeMode: Bool
        let select: (DosingMode) -> Void

        @Environment(\.dismiss) private var dismiss
        @State private var pending: DosingMode?

        var body: some View {
            SettingsScreen("Loop Mode", showsBackButton: false, action: SettingsNavigationAction(
                symbol: "checkmark", label: "Done", prominent: pending.map { $0 != mode } ?? false
            ) {
                if let pending, pending != mode, canChangeMode { select(pending) }
                dismiss()
            }) {
                LoopModeOptions(selection: pending ?? mode, fullLabels: true, canChangeMode: canChangeMode) {
                    pending = $0
                }
                .padding(10)
                .background(SettingsColors.chrome, in: .rect(cornerRadius: 26))
                .overlay(RoundedRectangle(cornerRadius: 26).strokeBorder(SettingsColors.edge))

                VStack(alignment: .leading, spacing: 16) {
                    Text("Loop Modes").font(.headline).foregroundStyle(.primary).accessibilityAddTraits(.isHeader)
                    Text(
                        "Trio analyzes your glucose every 5 minutes to determine how insulin delivery should adjust in each moment. Choose which adjustments Trio can make automatically. All Loop Modes require an active CGM and insulin pump."
                    )
                    if !canChangeMode {
                        Text("Add a CGM and pump to enable automated insulin delivery")
                    }
                    ForEach(DosingMode.settingsOptions) { choice in
                        Divider()
                        HStack(spacing: 9) {
                            LoopModeGlyph(mode: choice, tint: choice.settingsColor).frame(width: 17, height: 17)
                            Text(choice.settingsName).font(.headline)
                        }
                        Text(choice.settingsDescription)
                    }
                }
                .foregroundStyle(.secondary)
                .padding(.horizontal, 14)
                .padding(.top, 22)
            }
        }
    }
}

private struct LoopModeGlyph: View {
    let mode: DosingMode
    let tint: Color

    var body: some View {
        GeometryReader { proxy in
            let line = proxy.size.width * 0.18
            switch mode {
            case .open:
                Circle().trim(from: 0.14, to: 0.86)
                    .stroke(tint, style: StrokeStyle(lineWidth: line, lineCap: .round))
                    .rotationEffect(.degrees(-90))
                    .padding(line / 2)
            case .lowGlucoseSuspend:
                Circle().strokeBorder(tint, style: StrokeStyle(lineWidth: line, dash: [line * 1.48, line * 0.75]))
            default:
                Circle().strokeBorder(tint, lineWidth: line)
            }
        }
        .accessibilityHidden(true)
    }
}

private struct LoopModeOptions: View {
    let selection: DosingMode
    let fullLabels: Bool
    let canChangeMode: Bool
    let select: (DosingMode) -> Void

    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        let layout = typeSize.isAccessibilitySize ? AnyLayout(VStackLayout(spacing: 5)) : AnyLayout(HStackLayout(spacing: 4))
        layout {
            ForEach(DosingMode.settingsOptions) { mode in
                let selected = mode == selection
                let tint = selected ? mode.settingsColor : Color.primary
                Button {
                    select(mode)
                } label: {
                    VStack(spacing: fullLabels ? 12 : 5) {
                        LoopModeGlyph(mode: mode, tint: tint)
                            .frame(width: fullLabels ? 37 : 20, height: fullLabels ? 37 : 20)
                        Text(fullLabels ? mode.settingsName : mode.settingsShortName)
                            .font(fullLabels ? .subheadline.weight(.semibold) : .caption.weight(.medium))
                            .multilineTextAlignment(.center)
                    }
                    .foregroundStyle(tint)
                    .padding(fullLabels ? 12 : 8)
                    .frame(
                        minWidth: fullLabels ? 0 : 64,
                        maxWidth: fullLabels ? .infinity : nil,
                        minHeight: fullLabels ? 113 : 55
                    )
                    .background(tint.opacity(selected ? 0.13 : 0), in: .rect(cornerRadius: fullLabels ? 16 : 12))
                    .overlay {
                        if selected {
                            RoundedRectangle(cornerRadius: fullLabels ? 16 : 12).strokeBorder(tint.opacity(0.6))
                        }
                    }
                }
                .buttonStyle(.plain)
                .accessibilityAddTraits(selected ? .isSelected : [])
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

    var settingsColor: Color {
        switch self {
        case .closed,
             .lowGlucoseSuspend: return .green
        case .open: return .red
        case .basalTesting: return .orange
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
