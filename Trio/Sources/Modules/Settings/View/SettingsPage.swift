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
        .scrollContentBackground(.hidden)
        .background(appState.trioBackgroundColor(for: colorScheme))
    }
}

struct SettingsComingSoonView: View {
    let title: String

    var body: some View {
        SettingsScreen(title) {
            Text("Coming Soon").frame(maxWidth: .infinity)
        }
    }
}

extension View {
    func settingsCard() -> some View {
        listRowBackground(Color.chart)
    }
}
