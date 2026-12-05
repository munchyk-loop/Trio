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
            .tint(Color.tabBar)
            .toolbar {
                if let close {
                    ToolbarItem(placement: .cancellationAction) {
                        Button("Cancel", systemImage: "xmark", action: close)
                    }
                }
                if let action {
                    if action.prominent {
                        ToolbarItem(placement: .confirmationAction) {
                            if #available(iOS 26, *) {
                                Button(action.label, systemImage: action.symbol, role: .confirm, action: action.perform)
                            } else {
                                Button(action.label, systemImage: action.symbol, action: action.perform)
                            }
                        }
                    } else {
                        ToolbarItem(placement: .primaryAction) {
                            Button(action.label, systemImage: action.symbol, action: action.perform)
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
            if let title { Text(title.localized) }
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

    var body: some View {
        VStack(alignment: .leading) {
            Text(description.localized)
            if let help {
                Button("Learn more") { showingHelp = true }
                    .foregroundStyle(Color.tabBar)
                    .sheet(isPresented: $showingHelp) {
                        SettingsScreen(help.title, close: { showingHelp = false }) {
                            Text(help.detail.localized)
                                .textSelection(.enabled)
                                .settingsCard()
                        }
                    }
            }
        }
    }
}

struct SettingsNotice: View {
    let description: String
    let help: SettingsHelp?

    var body: some View {
        Section {
            SettingsHelpText(description: description, help: help)
                .font(.footnote)
                .foregroundStyle(.secondary)
        }
        .settingsCard()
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
            .settingsAnchor(title)
    }
}

struct SettingsWheelRow<Value: Hashable>: View {
    let title: String
    @Binding var selection: Value
    let choices: [Value]
    let label: (Value) -> String
    var searchTarget: String?
    @State private var expanded = false

    var body: some View {
        DisclosureGroup(isExpanded: $expanded) {
            Picker(title.localized, selection: $selection) {
                ForEach(choices, id: \.self) { option in
                    Text(label(option)).tag(option)
                }
                if !choices.contains(selection) {
                    Text(label(selection)).tag(selection)
                }
            }
            .pickerStyle(.wheel)
            .labelsHidden()
        } label: {
            SettingsField(title: title, value: label(selection), valueColor: Color.tabBar)
        }
        .settingsAnchor(searchTarget ?? title)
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
