import HealthKit
import SwiftUI
import Swinject

extension Settings {
    struct RootView: BaseView {
        let resolver: Resolver
        @StateObject var state = StateModel()

        @State private var searchText = ""
        @State private var showSearch = false
        @State private var dependenciesConnected = false
        @State private var versionInfo = VersionInfo()

        @Environment(\.scenePhase) private var scenePhase
        @Environment(SettingsSearchHighlight.self) private var searchHighlight
        @ObservedObject private var releaseNotesService = ReleaseNotesService.shared

        var body: some View {
            SettingsPage {
                if searchText.isEmpty {
                    categories
                } else {
                    searchResults
                }
            }
            .navigationTitle("Settings")
            .navigationBarTitleDisplayMode(.large)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    loopModeMenu
                }
                ToolbarItem(placement: .topBarTrailing) {
                    if !showSearch {
                        Button("Search", systemImage: "magnifyingglass") { showSearch = true }
                    }
                }
            }
            .searchable(text: $searchText, isPresented: $showSearch, placement: .navigationBarDrawer(displayMode: .automatic))
            .navigationDestination(for: SearchResultTarget.self) { target in
                state.view(for: target.screen)
                    .onAppear { searchHighlight.highlightedSetting = target.scrollLabel }
            }
            .screenNavigation(self)
            .onAppear {
                configureView()
                refreshDeviceStatus()
            }
            .onChange(of: scenePhase) { _, phase in
                if phase == .active {
                    refreshDeviceStatus()
                }
            }
            .task { await releaseNotesService.load() }
            .task { versionInfo = await VersionInfo.load() }
        }

        private var loopModeMenu: some View {
            LoopModeControl(
                mode: state.dosingMode,
                canChangeMode: dependenciesConnected,
                select: { mode in
                    refreshDeviceStatus()
                    if dependenciesConnected {
                        state.dosingMode = mode
                    }
                }
            )
        }

        private func refreshDeviceStatus() {
            guard !state.isInitial else { return }
            dependenciesConnected = state.hasCgmAndPump()
        }

        @ViewBuilder private var categories: some View {
            Section {
                NavigationLink(value: Screen.settingsProfile) {
                    ProfileCard()
                }
            }
            .settingsCard()

            if versionInfo.isBlacklisted {
                Section {
                    NavigationLink(value: Screen.settingsAbout) {
                        Label("Warning: Known issues. Update now.", systemImage: "exclamationmark.octagon.fill")
                            .foregroundStyle(Color.orange)
                    }
                }
                .settingsCard()
            }

            Section {
                category("Therapy", icon: .settingsTherapy, screen: .therapySettings)
                category("Algorithm", icon: .settingsAlgorithm, screen: .algorithmSettings)
                category("Safety Limits", icon: .settingsSafetyLimits, screen: .settingsSafetyLimits)
                category("Devices", icon: .settingsDevices, screen: .devices)
            }
            .settingsCard()

            Section {
                category("Notifications", icon: .settingsNotifications, screen: .notificationSettings)
                category("Customize", icon: .settingsCustomize, screen: .featureSettings)
            }
            .settingsCard()

            Section {
                category("Services", icon: .settingsServices, screen: .serviceSettings)
                category("Caregivers", icon: .settingsCaregivers, screen: .settingsCaregivers)
            }
            .settingsCard()

            Section {
                NavigationLink(value: Screen.settingsSupport) {
                    SettingsRow(title: "Support", icon: .settingsSupport)
                }
            }
            .settingsCard()

            Section {
                NavigationLink(value: Screen.settingsAbout) {
                    SettingsRow(title: "About", icon: .settingsAbout, value: Text(versionInfo.summary))
                }
                NavigationLink(value: Screen.settingsReleaseNotes) {
                    SettingsRow(
                        title: "Release Notes",
                        icon: .settingsReleaseNotes,
                        value: releaseNotesService.notes.map { Text($0.publishedDateString) }
                    )
                }
                .disabled(releaseNotesService.releases.isEmpty)
                SettingsRow(title: "Expiration", icon: .settingsExpiration, value: versionInfo.expiration)
            } header: {
                Text("App Info").textCase(nil)
            }
            .settingsCard()
        }

        private func category(_ title: LocalizedStringKey, icon: ImageResource, screen: Screen) -> some View {
            NavigationLink(value: screen) {
                SettingsRow(title: title, icon: icon)
            }
        }

        private var searchResults: some View {
            let results = SettingItems.filteredItems(
                searchText: searchText,
                healthDataAvailable: HKHealthStore.isHealthDataAvailable()
            )
            return Section("Search Results") {
                if results.isEmpty {
                    Text("No settings matching your search query")
                        .foregroundStyle(.secondary)
                } else {
                    ForEach(results) { result in
                        NavigationLink(value: result.destination) {
                            VStack(alignment: .leading, spacing: 4) {
                                Text(result.title.localized)
                                if !result.path.isEmpty {
                                    Text(result.path.map(\.localized).joined(separator: " › "))
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                }
                            }
                        }
                    }
                }
            }
            .settingsCard()
        }
    }
}

private struct ProfileCard: View {
    @ScaledMetric(relativeTo: .title2) private var avatarSize = 52.0

    var body: some View {
        HStack(spacing: 14) {
            Image(systemName: "person.crop.circle.fill")
                .font(.system(size: min(avatarSize, 64)))
                .foregroundStyle(.purple)
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 3) {
                Text("Profile")
                    .font(.headline)
                Text("Profile, Language & Units, and more")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
        }
        .padding(.vertical, 8)
        .accessibilityElement(children: .combine)
    }
}
