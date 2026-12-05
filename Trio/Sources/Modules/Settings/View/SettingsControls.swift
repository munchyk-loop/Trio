import SwiftUI

struct SettingsNavigationAction {
    let symbol: String
    let label: LocalizedStringKey
    var prominent = false
    let perform: () -> Void

    static func done(_ perform: @escaping () -> Void) -> Self {
        Self(symbol: "checkmark", label: "Done", prominent: true, perform: perform)
    }
}

struct SettingsToolbarButton: View {
    let action: SettingsNavigationAction

    var body: some View {
        if action.prominent {
            if #available(iOS 26, *) {
                Button(role: .confirm, action: action.perform) { icon }
                    .tint(Color.tabBar)
            } else {
                Button(action: action.perform) { icon }
                    .buttonStyle(.borderedProminent)
                    .tint(Color.tabBar)
            }
        } else {
            Button(action: action.perform) { icon }
                .tint(.primary)
        }
    }

    private var icon: some View {
        Image(systemName: action.symbol)
            .foregroundStyle(action.prominent ? .white : .primary)
            .accessibilityLabel(action.label)
    }
}

/// Shared navigation and appearance for the native Settings lists.
struct SettingsScreen<Content: View>: View {
    private let title: String
    private let close: (() -> Void)?
    private let action: SettingsNavigationAction?
    private let titleMode: NavigationBarItem.TitleDisplayMode
    private let content: Content

    init(
        _ title: String,
        close: (() -> Void)? = nil,
        action: SettingsNavigationAction? = nil,
        titleMode: NavigationBarItem.TitleDisplayMode = .inline,
        @ViewBuilder content: () -> Content
    ) {
        self.title = title
        self.close = close
        self.action = action
        self.titleMode = titleMode
        self.content = content()
    }

    var body: some View {
        if close != nil {
            NavigationStack { list }
                .presentationDetents([.large])
        } else {
            list
        }
    }

    private var list: some View {
        SettingsPage { content }
            .navigationTitle(title.localized)
            .navigationBarTitleDisplayMode(titleMode)
            .settingsHighlightScroll()
            .tint(.primary)
            .toolbar {
                if let close {
                    ToolbarItem(placement: .cancellationAction) {
                        SettingsToolbarButton(action: .init(symbol: "xmark", label: "Cancel", perform: close))
                    }
                }
                if let action {
                    if action.prominent {
                        ToolbarItem(placement: .confirmationAction) {
                            SettingsToolbarButton(action: action)
                        }
                    } else {
                        ToolbarItem(placement: .primaryAction) {
                            SettingsToolbarButton(action: action)
                        }
                    }
                }
            }
    }
}

struct SettingsGroup<Content: View>: View {
    var title: String?
    var description: String?
    var help: SettingsHelp?
    @ViewBuilder var content: Content

    var body: some View {
        Section {
            content
        } header: {
            if let title { Text(title.localized).textCase(nil) }
        } footer: {
            if let description {
                SettingsHelpText(description: description, help: help)
            }
        }
        .settingsCard()
    }
}

struct SettingsHelp {
    let title: String
    let detail: String
}

private struct SettingsHelpText: View {
    let description: String
    let help: SettingsHelp?
    @State private var showingHelp = false
    private static let helpURL = URL(string: "trio-settings-help://learn-more")!

    var body: some View {
        Text(footer)
            .tint(Color.tabBar)
            .environment(\.openURL, OpenURLAction { url in
                guard url == Self.helpURL else { return .systemAction }
                showingHelp = true
                return .handled
            })
            .sheet(isPresented: $showingHelp) {
                if let help {
                    SettingsScreen(help.title, close: { showingHelp = false }) {
                        Text(help.detail.localized)
                            .textSelection(.enabled)
                            .settingsCard()
                    }
                }
            }
    }

    private var footer: AttributedString {
        var text = AttributedString(description.localized)
        if help != nil {
            var link = AttributedString(String(localized: "Learn more"))
            link.link = Self.helpURL
            link.foregroundColor = Color.tabBar
            text += AttributedString(" ") + link
        }
        return text
    }
}

struct SettingsNotice: View {
    let description: String
    let help: SettingsHelp?

    var body: some View {
        let outline = RoundedRectangle(cornerRadius: 24)
        Section {
            SettingsHelpText(description: description, help: help)
                .font(.footnote)
                .foregroundStyle(.secondary)
        }
        .listRowBackground(
            outline.fill(Color.tabBar.opacity(0.12))
                .overlay { outline.strokeBorder(Color.tabBar.opacity(0.65)) }
        )
    }
}

struct SettingsField: View {
    let title: String
    var value: String?
    var icon: ImageResource?
    var symbol: String?
    var valueColor: Color = .secondary

    @ScaledMetric(relativeTo: .body) private var iconSize = 28.0

    var body: some View {
        if let value {
            LabeledContent {
                Text(value).foregroundStyle(valueColor)
            } label: {
                label
            }
        } else {
            label
        }
    }

    @ViewBuilder private var label: some View {
        if let icon {
            Label {
                Text(title.localized)
            } icon: {
                Image(icon)
                    .resizable()
                    .scaledToFit()
                    .frame(width: iconSize, height: iconSize)
            }
        } else if let symbol {
            Label(title.localized, systemImage: symbol)
        } else {
            Text(title.localized)
        }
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
            SettingsField(title: title, value: value, icon: icon, symbol: symbol)
        }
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
            .tint(Color.tabBar)
            .settingsAnchor(title)
    }
}

struct SettingsWheelRow<Value: Hashable>: View {
    let title: String
    @Binding var selection: Value
    let choices: [Value]
    let label: (Value) -> String
    var searchTarget: String?
    @State private var isPresented = false

    var body: some View {
        SettingsPickerPopover(title: title, value: label(selection), isPresented: $isPresented) {
            SettingsValuePicker(title: title, selection: $selection, choices: choices, label: label)
                .pickerStyle(.wheel)
                .labelsHidden()
                .frame(width: 185, height: 168)
        }
        .settingsAnchor(searchTarget ?? title)
    }
}

struct SettingsMenuRow<Value: Hashable>: View {
    let title: String
    @Binding var selection: Value
    let choices: [Value]
    let label: (Value) -> String
    var searchTarget: String?

    var body: some View {
        Menu {
            SettingsValuePicker(title: title, selection: $selection, choices: choices, label: label)
        } label: {
            LabeledContent {
                HStack(spacing: 5) {
                    Text(label(selection))
                    Image(systemName: "chevron.up.chevron.down")
                        .font(.caption.weight(.semibold))
                        .accessibilityHidden(true)
                }
                .foregroundStyle(Color.tabBar)
            } label: {
                Text(title.localized).foregroundStyle(.primary)
            }
            .contentShape(.rect)
        }
        .menuIndicator(.hidden)
        .settingsAnchor(searchTarget ?? title)
    }
}

struct SettingsPickerPopover<Content: View>: View {
    let title: String
    let value: String
    @Binding var isPresented: Bool
    @ViewBuilder var content: Content

    var body: some View {
        Button {
            isPresented = true
        } label: {
            LabeledContent {
                Text(value)
                    .foregroundStyle(Color.tabBar)
                    .popover(isPresented: $isPresented) {
                        content
                            .padding(8)
                            .presentationCompactAdaptation(.none)
                    }
            } label: {
                Text(title.localized).foregroundStyle(.primary)
            }
            .contentShape(.rect)
        }
        .accessibilityLabel(title.localized)
        .accessibilityValue(value)
    }
}

struct SettingsValuePicker<Value: Hashable>: View {
    let title: String
    @Binding var selection: Value
    let choices: [Value]
    let label: (Value) -> String

    var body: some View {
        Picker(title.localized, selection: $selection) {
            ForEach(choices, id: \.self) { option in
                Text(label(option)).tag(option)
            }
            if !choices.contains(selection) {
                Text(label(selection)).tag(selection)
            }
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
            .settingsAnchor(title)
    }
}

extension View {
    func settingsAnchor(_ title: String) -> some View {
        settingsSearchTarget(label: title.localized)
    }
}
