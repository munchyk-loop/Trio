import HealthKit
import SwiftUI
import Swinject

extension Settings {
    struct RootView: BaseView {
        let resolver: Resolver
        @StateObject var state = StateModel()

        @State private var searchText = ""
        @State private var showSearch = false
        @State private var loopMenuExpanded = false
        @State private var showLoopInfo = false
        @State private var dependenciesConnected = false
        @State private var versionInfo = VersionInfo()
        @FocusState private var searchFocused: Bool

        @Environment(\.scenePhase) private var scenePhase
        @Environment(\.accessibilityReduceMotion) private var reduceMotion
        @Environment(SettingsSearchHighlight.self) private var searchHighlight
        @ObservedObject private var releaseNotesService = ReleaseNotesService.shared

        var body: some View {
            VStack(spacing: 0) {
                header
                    .padding(.horizontal, 16)
                    .padding(.top, 6)
                    .padding(.bottom, 10)
                    .zIndex(1)

                SettingsScreen {
                    if showSearch {
                        searchResults
                    } else {
                        categories
                    }
                }
            }
            .accessibilityHidden(loopMenuExpanded)
            .overlay(alignment: .topLeading) {
                if loopMenuExpanded {
                    ZStack(alignment: .topLeading) {
                        Rectangle()
                            .fill(.clear)
                            .contentShape(Rectangle())
                            .onTapGesture { closeLoopMenu() }
                            .accessibilityHidden(true)
                        LoopModeMenu(
                            mode: state.dosingMode, canChangeMode: dependenciesConnected,
                            select: { mode in
                                setMode(mode)
                                closeLoopMenu()
                            },
                            moreInfo: {
                                closeLoopMenu()
                                showLoopInfo = true
                            }
                        )
                        .padding(.leading, 16)
                        .padding(.top, 6)
                        .transition(.opacity.combined(with: .scale(scale: 0.94, anchor: .topLeading)))
                        .accessibilityAction(.escape) { closeLoopMenu() }
                    }
                }
            }
            .sheet(isPresented: $showLoopInfo) {
                LoopModeInfoView(mode: state.dosingMode, canChangeMode: dependenciesConnected, select: setMode)
            }
            .background(SettingsColors.background)
            .navigationTitle("Settings")
            .toolbar(.hidden, for: .navigationBar)
            .navigationDestination(for: SearchResultTarget.self) { target in
                router.view(for: target.screen)
                    .onAppear { searchHighlight.highlightedSetting = target.scrollLabel }
            }
            .screenNavigation(self)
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

        private var header: some View {
            HStack(spacing: 12) {
                if !showSearch {
                    LoopModeControl(mode: state.dosingMode) {
                        refreshDeviceStatus()
                        withAnimation(searchAnimation) { loopMenuExpanded = true }
                    }
                    .transition(.opacity)
                    Spacer(minLength: 0)
                }

                HStack(spacing: 10) {
                    Button {
                        if !showSearch {
                            withAnimation(searchAnimation) { showSearch = true }
                            searchFocused = true
                        }
                    } label: {
                        Image(systemName: "magnifyingglass")
                            .font(.system(size: 19, weight: .semibold))
                            .frame(width: 44, height: 44)
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("Search Settings")
                    .accessibilityHidden(showSearch)

                    if showSearch {
                        TextField("Search Settings", text: $searchText)
                            .focused($searchFocused)
                            .autocorrectionDisabled()
                            .submitLabel(.search)
                            .padding(.trailing, 4)
                            .transition(.opacity)
                        if !searchText.isEmpty {
                            Button {
                                searchText = ""
                            } label: {
                                Image(systemName: "xmark.circle.fill").padding(10)
                            }
                            .buttonStyle(.plain)
                            .accessibilityLabel("Clear search")
                        }
                    }
                }
                .frame(maxWidth: showSearch ? .infinity : 44)
                .background(SettingsColors.chrome, in: Capsule())
                .overlay(Capsule().strokeBorder(SettingsColors.edge))
                .clipped()

                if showSearch {
                    SettingsCircleButton(symbol: "xmark", label: "Cancel search") {
                        searchFocused = false
                        withAnimation(searchAnimation) {
                            searchText = ""
                            showSearch = false
                        }
                    }
                    .transition(.opacity)
                }
            }
        }

        private var searchAnimation: Animation? { reduceMotion ? nil : .spring(duration: 0.32, bounce: 0.12) }

        private func closeLoopMenu() {
            withAnimation(searchAnimation) { loopMenuExpanded = false }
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
            Text("Settings")
                .font(.largeTitle.weight(.bold))
                .padding(.horizontal, 8)
                .accessibilityAddTraits(.isHeader)
            SettingsGroup {
                NavigationLink(value: Screen.settingsProfile) { ProfileCard() }
                    .buttonStyle(.plain)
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
                SettingsRow(title: "Expiration", icon: .settingsExpiration, value: versionInfo.expiration)
                    .settingsRowSurface()
            }
        }

        @ViewBuilder private var searchResults: some View {
            let results = SettingItems.filteredItems(
                searchText: searchText,
                healthDataAvailable: HKHealthStore.isHealthDataAvailable()
            )
            if !searchText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                if results.isEmpty {
                    ContentUnavailableView.search(text: searchText)
                } else {
                    SettingsGroup {
                        ForEach(results) { result in
                            if result.screen == .settings {
                                Button {
                                    searchFocused = false
                                    refreshDeviceStatus()
                                    showLoopInfo = true
                                } label: {
                                    searchResultLabel(result)
                                }
                                .buttonStyle(.plain)
                            } else {
                                NavigationLink(value: result.destination) {
                                    searchResultLabel(result)
                                }
                                .buttonStyle(.plain)
                                .simultaneousGesture(TapGesture().onEnded { searchFocused = false })
                            }
                        }
                    }
                }
            }
        }

        private func searchResultLabel(_ result: SettingItem) -> some View {
            HStack {
                VStack(alignment: .leading, spacing: 5) {
                    Text(result.title.localized).foregroundStyle(.primary)
                    if !result.path.isEmpty {
                        Text(result.path.map(\.localized).joined(separator: " › "))
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
                Spacer()
                Image(systemName: "chevron.right").font(.caption.weight(.semibold))
                    .foregroundStyle(.secondary)
                    .accessibilityHidden(true)
            }
            .settingsRowSurface()
        }
    }
}

private struct ProfileCard: View {
    @ScaledMetric(relativeTo: .title2) private var avatarSize = 54.0
    @AppStorage("settingsProfileName") private var name = ""

    var body: some View {
        HStack(spacing: 14) {
            ProfileAvatar(name: name, size: min(avatarSize, 68))
            VStack(alignment: .leading, spacing: 3) {
                if name.isEmpty {
                    Text("Profile").font(.headline)
                } else {
                    Text(name).font(.headline)
                }
                Text("Profile, Language & Units, and more")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
            Spacer(minLength: 4)
            Image(systemName: "chevron.right")
                .font(.caption.weight(.semibold))
                .foregroundStyle(.secondary)
                .accessibilityHidden(true)
        }
        .padding(.vertical, 7)
        .settingsRowSurface()
        .accessibilityElement(children: .combine)
    }
}
