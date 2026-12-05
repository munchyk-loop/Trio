import SwiftUI

enum SettingsColors {
    static let accent = Color(
        light: UIColor(red: 0.25, green: 0.28, blue: 0.68, alpha: 1),
        dark: UIColor(red: 0.52, green: 0.55, blue: 0.99, alpha: 1)
    )
    static let card = Color(light: .white, dark: UIColor(red: 0.12, green: 0.16, blue: 0.21, alpha: 1))
    static let chrome = Color(light: .white, dark: UIColor(red: 0.055, green: 0.15, blue: 0.225, alpha: 1))
    static let edge = Color(
        light: UIColor(white: 0, alpha: 0.10),
        dark: UIColor(red: 0.11, green: 0.27, blue: 0.40, alpha: 1)
    )

    static let divider = Color(light: UIColor(white: 0, alpha: 0.10), dark: UIColor(white: 1, alpha: 0.13))

    static var background: some View {
        LinearGradient(
            stops: [
                .init(color: Color(
                    light: UIColor(red: 0.91, green: 0.94, blue: 0.98, alpha: 1),
                    dark: UIColor(red: 0.042, green: 0.133, blue: 0.206, alpha: 1)
                ), location: 0.34),
                .init(color: Color(
                    light: UIColor(red: 0.97, green: 0.97, blue: 0.99, alpha: 1),
                    dark: UIColor(red: 0.024, green: 0.067, blue: 0.116, alpha: 1)
                ), location: 1)
            ],
            startPoint: .top,
            endPoint: .bottom
        )
        .ignoresSafeArea()
    }
}

private extension Color {
    init(light: UIColor, dark: UIColor) {
        self.init(uiColor: UIColor { traits in traits.userInterfaceStyle == .dark ? dark : light })
    }
}

struct SettingsNavigationAction {
    let symbol: String
    let label: LocalizedStringKey
    var prominent = false
    let perform: () -> Void

    static func done(_ perform: @escaping () -> Void) -> Self {
        Self(symbol: "checkmark", label: "Done", prominent: true, perform: perform)
    }
}

struct SettingsScreen<Content: View>: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(SettingsSearchHighlight.self) private var highlight: SettingsSearchHighlight?
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private let title: String?
    private let close: (() -> Void)?
    private let showsBackButton: Bool
    private let action: SettingsNavigationAction?
    private let content: Content

    init(
        _ title: String? = nil,
        close: (() -> Void)? = nil,
        showsBackButton: Bool = true,
        action: SettingsNavigationAction? = nil,
        @ViewBuilder content: () -> Content
    ) {
        self.title = title
        self.close = close
        self.showsBackButton = showsBackButton
        self.action = action
        self.content = content()
    }

    var body: some View {
        VStack(spacing: 0) {
            if let title {
                HStack(spacing: 12) {
                    if showsBackButton {
                        SettingsCircleButton(
                            symbol: close == nil ? "chevron.left" : "xmark",
                            label: close == nil ? "Back" : "Cancel"
                        ) {
                            if let close { close() } else { dismiss() }
                        }
                    } else {
                        Color.clear.frame(width: 44, height: 44).accessibilityHidden(true)
                    }
                    Text(title.localized)
                        .font(.headline)
                        .multilineTextAlignment(.center)
                        .frame(maxWidth: .infinity)
                        .accessibilityAddTraits(.isHeader)
                    if let action {
                        SettingsCircleButton(
                            symbol: action.symbol, label: action.label, prominent: action.prominent, action: action.perform
                        )
                    } else {
                        Color.clear.frame(width: 44, height: 44).accessibilityHidden(true)
                    }
                }
                .padding(.horizontal, 16)
                .padding(.top, 6)
                .padding(.bottom, 10)
            }
            ScrollViewReader { proxy in
                ScrollView {
                    VStack(alignment: .leading, spacing: 28) { content }
                        .frame(maxWidth: 560)
                        .padding(.horizontal, 16)
                        .padding(.top, title == nil ? 8 : 18)
                        .padding(.bottom, 32)
                        .frame(maxWidth: .infinity)
                }
                .scrollDismissesKeyboard(.interactively)
                .task(id: highlight?.highlightedSetting) {
                    guard let target = highlight?.highlightedSetting else { return }
                    try? await Task.sleep(for: .milliseconds(280))
                    guard !Task.isCancelled else { return }
                    withAnimation(reduceMotion ? nil : .easeOut(duration: 0.23)) { proxy.scrollTo(target, anchor: .center) }
                }
            }
        }
        .background(SettingsColors.background)
        .tint(SettingsColors.accent)
        .toolbar(.hidden, for: .navigationBar)
    }
}

struct SettingsCircleButton: View {
    let symbol: String
    let label: LocalizedStringKey
    var prominent = false
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Image(systemName: symbol)
                .font(.system(size: 19, weight: .semibold))
                .frame(width: 44, height: 44)
                .foregroundStyle(prominent ? Color.white : Color.primary)
                .background(prominent ? SettingsColors.accent : SettingsColors.chrome, in: Circle())
                .overlay(Circle().strokeBorder(SettingsColors.edge, lineWidth: prominent ? 0 : 1))
        }
        .buttonStyle(.plain)
        .accessibilityLabel(Text(label))
    }
}

struct SettingsGroup<Content: View>: View {
    var title: String?
    var description: String?
    var help: SettingsHelp?
    @ViewBuilder var content: Content

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            if let title {
                Text(title.localized)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.secondary)
                    .padding(.horizontal, 16)
                    .accessibilityAddTraits(.isHeader)
            }
            VStack(spacing: 0.5) { content }
                .background(SettingsColors.card.overlay(SettingsColors.divider))
                .clipShape(.rect(cornerRadius: 23))
            if let description {
                SettingsHelpText(description: description, help: help)
                    .padding(.horizontal, 16)
            }
        }
    }
}

struct SettingsHelp: Identifiable {
    let title: String
    let detail: String
    var id: String { title }
}

struct SettingsHelpText: View {
    let description: String
    var help: SettingsHelp?
    @State private var selectedHelp: SettingsHelp?

    var body: some View {
        VStack(alignment: .leading, spacing: 5) {
            Text(description.localized)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
            if let help {
                Button("Learn more") { selectedHelp = help }
                    .buttonStyle(.plain)
                    .foregroundStyle(SettingsColors.accent)
                    .padding(.vertical, 4)
            }
        }
        .font(.footnote)
        .sheet(item: $selectedHelp) { selected in
            SettingsHelpSheet(help: selected)
                .presentationDetents([.medium, .large])
        }
    }
}

private struct SettingsHelpSheet: View {
    let help: SettingsHelp
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        SettingsScreen(help.title, close: { dismiss() }) {
            Text(help.detail.localized)
                .frame(maxWidth: .infinity, alignment: .leading)
                .fixedSize(horizontal: false, vertical: true)
                .padding(.horizontal, 8)
                .textSelection(.enabled)
        }
    }
}

struct SettingsNotice: View {
    let description: String
    let help: SettingsHelp?

    var body: some View {
        SettingsHelpText(description: description, help: help)
            .padding(14)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(SettingsColors.accent.opacity(0.11), in: .rect(cornerRadius: 17))
            .overlay(RoundedRectangle(cornerRadius: 17).strokeBorder(SettingsColors.accent.opacity(0.75)))
    }
}

struct SettingsField: View {
    enum Accessory {
        case none
        case chevron
        case wheel
    }

    let title: String
    var value: String?
    var icon: ImageResource?
    var symbol: String?
    var accessory = Accessory.none
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        HStack(spacing: 12) {
            if let icon {
                Image(icon).resizable().scaledToFit().frame(width: 29, height: 29).accessibilityHidden(true)
            } else if let symbol {
                Image(systemName: symbol).frame(width: 24).accessibilityHidden(true)
            }

            let layout = value != nil && typeSize.isAccessibilitySize
                ? AnyLayout(VStackLayout(alignment: .leading, spacing: 4))
                : AnyLayout(HStackLayout(spacing: 10))
            layout {
                Text(title.localized)
                    .foregroundStyle(.primary)
                    .frame(maxWidth: .infinity, alignment: .leading)
                if let value {
                    Text(value).foregroundStyle(accessory == .wheel ? SettingsColors.accent : .secondary)
                        .multilineTextAlignment(typeSize.isAccessibilitySize ? .leading : .trailing)
                }
            }
            if accessory != .none {
                Image(systemName: accessory == .wheel ? "chevron.up.chevron.down" : "chevron.right")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(accessory == .wheel ? SettingsColors.accent : .secondary)
                    .accessibilityHidden(true)
            }
        }
        .accessibilityElement(children: .combine)
        .settingsRowSurface()
    }
}

struct SettingsLinkRow: View {
    let title: String
    let destination: Screen
    var value: String?
    var icon: ImageResource?
    var symbol: String?
    var target: String?

    var body: some View {
        NavigationLink(value: destination) {
            SettingsField(title: title, value: value, icon: icon, symbol: symbol, accessory: .chevron)
        }
        .buttonStyle(.plain)
        .settingsAnchor(target ?? title)
    }
}

struct SettingsToggleRow: View {
    let title: String
    @Binding var isOn: Bool

    init(_ title: String, isOn: Binding<Bool>) {
        self.title = title
        _isOn = isOn
    }

    var body: some View {
        Toggle(title.localized, isOn: $isOn)
            .tint(SettingsColors.accent)
            .settingsRowSurface()
            .settingsAnchor(title)
    }
}

struct SettingsWheelRow<Value: Hashable>: View {
    let title: String
    @Binding var selection: Value
    let choices: [Value]
    let label: (Value) -> String
    var searchTarget: String?
    @State private var showingWheel = false

    var body: some View {
        Button { showingWheel = true } label: {
            SettingsField(title: title, value: label(selection), accessory: .wheel)
        }
        .buttonStyle(.plain)
        .settingsAnchor(searchTarget ?? title)
        .sheet(isPresented: $showingWheel) {
            SettingsWheelSheet(title: title, selected: selection, choices: choices, label: label) { selection = $0 }
                .presentationDetents([.medium, .large])
                .presentationDragIndicator(.visible)
        }
    }
}

private struct SettingsWheelSheet<Value: Hashable>: View {
    let title: String
    let choices: [Value]
    let label: (Value) -> String
    let save: (Value) -> Void
    @Environment(\.dismiss) private var dismiss
    @State private var draft: Value

    init(title: String, selected: Value, choices: [Value], label: @escaping (Value) -> String, save: @escaping (Value) -> Void) {
        self.title = title
        self.choices = choices.contains(selected) ? choices : [selected] + choices
        self.label = label
        self.save = save
        _draft = State(initialValue: selected)
    }

    var body: some View {
        SettingsScreen(title, close: { dismiss() }, action: .done {
            save(draft)
            dismiss()
        }) {
            Picker(title.localized, selection: $draft) {
                ForEach(choices, id: \.self) { option in Text(label(option)).tag(option) }
            }
            .labelsHidden()
            .pickerStyle(.wheel)
            .frame(maxWidth: .infinity)
        }
    }
}

struct SettingsNumberRow: View {
    let title: String
    @Binding var selection: Decimal
    let setting: PickerSetting
    var units: GlucoseUnits = .mgdL
    var suffix: String?
    var searchTarget: String?

    var body: some View {
        SettingsWheelRow(
            title: title,
            selection: $selection,
            choices: PickerSettingsProvider.shared.generatePickerValues(from: setting, units: units),
            label: format,
            searchTarget: searchTarget
        )
    }

    func format(_ value: Decimal) -> String {
        let formatted = setting.type == .glucose ? value.formatted(for: units) : value.formatted()
        if let suffix { return "\(formatted) \(suffix)" }
        switch setting.type {
        case .glucose: return "\(formatted) \(units.rawValue)"
        case .factor: return value.formatted(.percent)
        case .gram: return String(localized: "\(formatted) g")
        case .insulinUnit: return String(localized: "\(formatted) U")
        case .insulinUnitPerHour: return String(localized: "\(formatted) U/hr")
        case .minute: return String(localized: "\(formatted) min")
        case .hour: return String(localized: "\(formatted) hr")
        }
    }
}

struct SettingsTextRow: View {
    let title: String
    @Binding var value: String

    var body: some View {
        TextField(title.localized, text: $value)
            .settingsRowSurface()
            .settingsAnchor(title)
    }
}

struct SettingsAnchor: ViewModifier {
    let title: String
    @Environment(SettingsSearchHighlight.self) private var highlight: SettingsSearchHighlight?

    func body(content: Content) -> some View {
        let id = title.localized
        content
            .id(id)
            .overlay {
                if highlight?.highlightedSetting == id {
                    RoundedRectangle(cornerRadius: 12)
                        .strokeBorder(SettingsColors.accent.opacity(0.75), lineWidth: 1.5)
                        .allowsHitTesting(false)
                        .task {
                            try? await Task.sleep(for: .seconds(2))
                            guard !Task.isCancelled, highlight?.highlightedSetting == id else { return }
                            highlight?.highlightedSetting = nil
                        }
                }
            }
    }
}

extension View {
    func settingsRowSurface() -> some View {
        padding(.horizontal, 16)
            .padding(.vertical, 10)
            .frame(minHeight: 52)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(SettingsColors.card)
            .contentShape(Rectangle())
    }

    func settingsAnchor(_ title: String) -> some View {
        modifier(SettingsAnchor(title: title))
    }
}
