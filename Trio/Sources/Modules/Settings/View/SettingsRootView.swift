import HealthKit
import SwiftUI
import Swinject

extension Settings {
    struct RootView: BaseView {
        let resolver: Resolver
        @StateObject var state = StateModel()

        @State private var searchText = ""
        @State private var searching = false
        @State private var showLoopMenu = false
        @State private var showLoopInfo = false
        @State private var dependenciesConnected = false
        @State private var versionInfo = VersionInfo()

        @Environment(\.scenePhase) private var scenePhase
        @Environment(SettingsSearchHighlight.self) private var searchHighlight
        @ObservedObject private var releaseNotesService = ReleaseNotesService.shared

        var body: some View {
            searchableSettings
                .navigationDestination(for: SearchResultTarget.self) { target in
                    router.view(for: target.screen)
                        .onAppear {
                            searching = false
                            searchText = ""
                            searchHighlight.highlightedSetting = target.scrollLabel
                        }
                }
                .screenNavigation(self)
                .sheet(isPresented: $showLoopInfo) {
                    LoopModeInfoView(mode: state.dosingMode, canChangeMode: dependenciesConnected, select: setMode)
                }
                .onAppear {
                    configureView()
                    refreshDeviceStatus()
                }
                .onChange(of: scenePhase) { _, phase in
                    if phase == .active { refreshDeviceStatus() }
                }
                .task { await releaseNotesService.load() }
                .task { versionInfo = await VersionInfo.load() }
        }

        @ViewBuilder private var searchableSettings: some View {
            if #available(iOS 26, *) {
                settings
                    .searchable(text: $searchText, isPresented: $searching, prompt: "Search Settings")
                    .toolbar {
                        DefaultToolbarItem(kind: .search, placement: .topBarTrailing)
                    }
                    .searchToolbarBehavior(.minimize)
            } else {
                settings.searchable(
                    text: $searchText,
                    isPresented: $searching,
                    placement: .navigationBarDrawer,
                    prompt: "Search Settings"
                )
            }
        }

        private var settings: some View {
            SettingsScreen("Settings", titleMode: .large) {
                if searching, !searchText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                    searchResults
                } else {
                    categories
                }
            }
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    LoopModeControl(
                        mode: state.dosingMode,
                        canChangeMode: dependenciesConnected,
                        isPresented: $showLoopMenu
                    ) {
                        refreshDeviceStatus()
                        showLoopMenu = true
                    } select: { mode in
                        setMode(mode)
                    } moreInfo: {
                        showLoopInfo = true
                    }
                }
            }
        }

        private func refreshDeviceStatus() {
            guard !state.isInitial else { return }
            dependenciesConnected = state.hasCgmAndPump()
        }

        private func setMode(_ mode: DosingMode) {
            refreshDeviceStatus()
            if dependenciesConnected { state.dosingMode = mode }
        }

        @ViewBuilder private var categories: some View {
            SettingsGroup {
                NavigationLink(value: Screen.settingsProfile) { ProfileCard() }
            }

            if versionInfo.isBlacklisted {
                SettingsGroup {
                    SettingsLinkRow(
                        title: "Warning: Known issues. Update now.",
                        destination: .settingsAbout,
                        symbol: "exclamationmark.octagon.fill"
                    )
                }
            }

            SettingsGroup {
                SettingsLinkRow(title: "Therapy", destination: .therapySettings, icon: .settingsTherapy)
                SettingsLinkRow(title: "Algorithm", destination: .algorithmSettings, icon: .settingsAlgorithm)
                SettingsLinkRow(title: "Safety Limits", destination: .settingsSafetyLimits, icon: .settingsSafetyLimits)
                SettingsLinkRow(title: "Devices", destination: .devices, icon: .settingsDevices)
            }
            SettingsGroup {
                SettingsLinkRow(title: "Notifications", destination: .notificationSettings, icon: .settingsNotifications)
                SettingsLinkRow(title: "Customize", destination: .featureSettings, icon: .settingsCustomize)
            }
            SettingsGroup {
                SettingsLinkRow(title: "Services", destination: .serviceSettings, icon: .settingsServices)
                SettingsLinkRow(title: "Caregivers", destination: .settingsCaregivers, icon: .settingsCaregivers)
            }
            SettingsGroup {
                SettingsLinkRow(title: "Support", destination: .settingsSupport, icon: .settingsSupport)
            }
            SettingsGroup(title: "App Info") {
                SettingsLinkRow(title: "About", destination: .settingsAbout, value: versionInfo.summary, icon: .settingsAbout)
                SettingsLinkRow(
                    title: "Release Notes",
                    destination: .settingsReleaseNotes,
                    value: releaseNotesService.notes?.publishedDateString,
                    icon: .settingsReleaseNotes
                )
                if let expiration = versionInfo.expiration {
                    LabeledContent {
                        expiration
                    } label: {
                        SettingsField(title: "Expiration", icon: .settingsExpiration)
                    }
                } else {
                    SettingsField(title: "Expiration", icon: .settingsExpiration)
                }
            }
        }

        @ViewBuilder private var searchResults: some View {
            let results = SettingItems.filteredItems(
                searchText: searchText,
                healthDataAvailable: HKHealthStore.isHealthDataAvailable()
            )
            if results.isEmpty {
                ContentUnavailableView.search(text: searchText)
                    .listRowBackground(Color.clear)
            } else {
                SettingsGroup {
                    ForEach(results) { result in
                        if result.screen == .settings {
                            Button {
                                searching = false
                                refreshDeviceStatus()
                                showLoopInfo = true
                            } label: {
                                searchResultLabel(result)
                            }
                        } else {
                            NavigationLink(value: result.destination) {
                                searchResultLabel(result)
                            }
                        }
                    }
                }
            }
        }

        private func searchResultLabel(_ result: SettingItem) -> some View {
            VStack(alignment: .leading) {
                Text(result.title.localized)
                if !result.path.isEmpty {
                    Text(result.path.map(\.localized).joined(separator: " › "))
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
            }
        }
    }
}

private struct ProfileCard: View {
    @AppStorage("settingsProfileName") private var name = ""

    var body: some View {
        Label {
            VStack(alignment: .leading) {
                Text(name.isEmpty ? String(localized: "Profile") : name)
                    .font(.headline)
                Text("Profile, Language & Units, and more")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
        } icon: {
            ProfileAvatar()
        }
    }
}
