import SwiftUI
import Swinject
import UIKit

extension Settings {
    struct VersionInfo {
        var latestVersion: String?
        var isUpdateAvailable = false
        var isBlacklisted = false
        var latestDevVersion: String?
        var isDevUpdateAvailable = false

        var buildDetails: BuildDetails { .shared }
        var version: String { Bundle.main.appDevVersion ?? String(localized: "Unknown") }
        var build: String { Bundle.main.buildVersionNumber ?? String(localized: "Unknown") }
        var summary: String { "\(buildDetails.trioBranch) · \(version)" }

        var expiration: Text? {
            if let date = buildDetails.calculateExpirationDate() {
                return Text(date, format: .dateTime.year().month(.abbreviated).day())
            }
            #if targetEnvironment(simulator)
                return Text("Simulator Build has no expiry")
            #else
                return nil
            #endif
        }

        @MainActor static func load() async -> Self {
            let (_, version, isNewer, isBlacklisted) = await AppVersionChecker.shared.refreshVersionInfo()
            var result = Self(latestVersion: version, isUpdateAvailable: isNewer, isBlacklisted: isBlacklisted)
            if result.buildDetails.trioBranch != "main" {
                (result.latestDevVersion, result.isDevUpdateAvailable) = await AppVersionChecker.shared.checkForNewDevVersion()
            }
            return result
        }
    }

    struct AboutView: View {
        @State private var versionInfo = VersionInfo()

        var body: some View {
            SettingsPage {
                Section {
                    SettingsRow(title: "Version", value: Text(versionInfo.version))
                    SettingsRow(title: "Branch", value: Text(versionInfo.buildDetails.trioBranch))
                    SettingsRow(title: "Build", value: Text(versionInfo.build))
                    SettingsRow(title: "Commit", value: Text(versionInfo.buildDetails.trioCommitSHA))
                } header: {
                    Text("Trio").textCase(nil)
                }
                .settingsCard()

                Section {
                    versionRow("Latest main", version: versionInfo.latestVersion, hasUpdate: versionInfo.isUpdateAvailable)
                    if versionInfo.buildDetails.trioBranch != "main" {
                        versionRow(
                            "Latest dev",
                            version: versionInfo.latestDevVersion,
                            hasUpdate: versionInfo.isDevUpdateAvailable
                        )
                    }
                    if versionInfo.isBlacklisted {
                        Label("Warning: Known issues. Update now.", systemImage: "exclamationmark.octagon.fill")
                            .foregroundStyle(.red)
                    }
                }
                .settingsCard()

                if !versionInfo.buildDetails.submodules.isEmpty {
                    Section {
                        ForEach(versionInfo.buildDetails.submodules.keys.sorted(), id: \.self) { name in
                            if let info = versionInfo.buildDetails.submodules[name] {
                                KeyValueRow(key: name, value: info.commitSHA)
                            }
                        }
                    } header: {
                        Text("Submodules").textCase(nil)
                    }
                    .settingsCard()
                }
            }
            .navigationTitle("About")
            .task { versionInfo = await VersionInfo.load() }
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        UIPasteboard.general.string =
                            "Trio v\(versionInfo.version) (\(versionInfo.build)) \(versionInfo.buildDetails.branchAndSha)"
                        UINotificationFeedbackGenerator().notificationOccurred(.success)
                    } label: {
                        Label("Copy version information", systemImage: "doc.on.doc")
                    }
                }
            }
        }

        private func versionRow(_ title: LocalizedStringKey, version: String?, hasUpdate: Bool) -> some View {
            SettingsRow(
                title: title,
                value: version.map { number in
                    Text(number) + Text(" ") + Text(Image(systemName: hasUpdate ? "arrow.up.circle.fill" : "checkmark.circle.fill"))
                }
            )
            .accessibilityHint(hasUpdate ? Text("Update available") : Text(""))
        }
    }

    struct SupportView: BaseView {
        let resolver: Resolver
        @StateObject var state = StateModel()

        var body: some View {
            SettingsPage {
                Section {
                    ReportLinkRow(title: "Trio Discord", url: "https://discord.triodocs.org")
                    ReportLinkRow(title: "Trio Facebook", url: "https://facebook.triodocs.org")
                    ReportLinkRow(title: "Trio Help Guide", url: "https://triodocs.org/")
                } header: {
                    Text("Community Assistance").textCase(nil)
                }
                .settingsCard()

                Section {
                    LogShareRow(
                        title: "App Logs",
                        footnote: "Save the file or send it to someone helping you on Discord or Facebook. Contains glucose, insulin and carbs; passwords and serial numbers are removed.",
                        kinds: state.logKinds,
                        logExport: state.logExport
                    )
                    ReportLinkRow(
                        title: "Report a Problem",
                        footnote: "Public. Only for bugs you can describe without personal or health data.",
                        url: "https://github.com/nightscout/Trio/issues/new/choose"
                    )
                } header: {
                    Text("Troubleshooting & Concerns").textCase(nil)
                }
                .settingsCard()

                Section {
                    NavigationLink("Anonymized Sharing", value: Screen.appDiagnostics)
                } header: {
                    Text("Analytics").textCase(nil)
                }
                .settingsCard()
            }
            .navigationTitle("Support")
            .onAppear(perform: configureView)
        }
    }
    struct ReleaseNotesView: View {
        @ObservedObject private var service = ReleaseNotesService.shared

        var body: some View {
            Group {
                if service.releases.isEmpty {
                    SettingsPage {
                        Section {
                            Text("Release notes are unavailable.")
                        }
                        .settingsCard()
                    }
                    .navigationTitle("Release Notes")
                } else {
                    ReleaseNotesListView(releases: service.releases)
                }
            }
            .task { await service.load() }
        }
    }

}
