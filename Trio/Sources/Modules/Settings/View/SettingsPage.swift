import SwiftUI

struct SettingsPage<Content: View>: View {
    @Environment(\.colorScheme) private var colorScheme
    @Environment(AppState.self) private var appState

    private let content: Content

    init(@ViewBuilder content: () -> Content) {
        self.content = content()
    }

    var body: some View {
        List {
            content
        }
        .listStyle(.insetGrouped)
        .listSectionSpacing(28)
        .scrollContentBackground(.hidden)
        .background(appState.trioBackgroundColor(for: colorScheme))
        .navigationBarTitleDisplayMode(.inline)
    }
}

struct SettingsRow: View {
    let title: LocalizedStringKey
    var icon: ImageResource?
    var value: Text?

    @ScaledMetric(relativeTo: .body) private var iconSize = 28.0
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    var body: some View {
        HStack(spacing: 14) {
            if let icon {
                Image(icon)
                    .resizable()
                    .scaledToFit()
                    .frame(width: min(iconSize, 42), height: min(iconSize, 42))
                    .accessibilityHidden(true)
            }

            if let value {
                let layout = dynamicTypeSize.isAccessibilitySize
                    ? AnyLayout(VStackLayout(alignment: .leading, spacing: 4))
                    : AnyLayout(HStackLayout(alignment: .firstTextBaseline, spacing: 10))
                layout {
                    Text(title).foregroundStyle(.primary)
                    if !dynamicTypeSize.isAccessibilitySize {
                        Spacer(minLength: 0)
                    }
                    value.foregroundStyle(.secondary)
                }
            } else {
                Text(title).foregroundStyle(.primary)
            }
        }
        .accessibilityElement(children: .combine)
    }
}

struct SettingsUpcomingRow: View {
    let title: String

    init(_ title: String.LocalizationValue) {
        self.title = String(localized: title)
    }

    var body: some View {
        NavigationLink {
            SettingsComingSoonView(title: title)
        } label: {
            Text(title)
        }
        .settingsSearchTarget(label: title)
    }
}

struct SettingsComingSoonView: View {
    let title: String

    var body: some View {
        SettingsPage {
            Section {
                Text("Coming Soon")
            }
            .settingsCard()
        }
        .navigationTitle(title)
    }
}

extension View {
    func settingsCard() -> some View {
        listRowBackground(Color.chart)
    }
}
