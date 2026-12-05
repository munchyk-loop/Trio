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
            SettingsScreen("About") {
                SettingsGroup(title: "Trio") {
                    SettingsField(title: "Version", value: versionInfo.version)
                        .contextMenu {
                            Button("Copy version information", systemImage: "doc.on.doc") {
                                UIPasteboard.general.string =
                                    "Trio v\(versionInfo.version) (\(versionInfo.build)) \(versionInfo.buildDetails.branchAndSha)"
                                UINotificationFeedbackGenerator().notificationOccurred(.success)
                            }
                        }
                    SettingsField(title: "Branch", value: versionInfo.buildDetails.trioBranch)
                    SettingsField(title: "Build", value: versionInfo.buildDetails.trioCommitSHA)
                }
                SettingsGroup {
                    versionRow("Latest main", version: versionInfo.latestVersion, hasUpdate: versionInfo.isUpdateAvailable)
                    if versionInfo.buildDetails.trioBranch != "main" {
                        versionRow(
                            "Latest dev",
                            version: versionInfo.latestDevVersion,
                            hasUpdate: versionInfo.isDevUpdateAvailable
                        )
                    }
                    if versionInfo.isBlacklisted {
                        SettingsField(title: "Warning: Known issues. Update now.", symbol: "exclamationmark.octagon.fill")
                    }
                }
                if !versionInfo.buildDetails.submodules.isEmpty {
                    SettingsGroup(title: "Submodules") {
                        ForEach(versionInfo.buildDetails.submodules.keys.sorted(), id: \.self) { name in
                            if let info = versionInfo.buildDetails.submodules[name] {
                                SettingsField(title: name, value: info.commitSHA)
                            }
                        }
                    }
                }
            }
            .task { versionInfo = await VersionInfo.load() }
        }

        private func versionRow(_ title: String, version: String?, hasUpdate: Bool) -> some View {
            LabeledContent {
                if let version {
                    HStack(spacing: 5) {
                        Text(version)
                        Image(systemName: hasUpdate ? "arrow.up.circle.fill" : "checkmark.circle.fill")
                            .accessibilityHidden(true)
                    }
                    .foregroundStyle(hasUpdate ? Color.orange : .loopGreen)
                    .accessibilityHint(hasUpdate ? Text("Update available") : Text(""))
                }
            } label: {
                Text(title.localized)
            }
        }
    }

    struct SupportView: BaseView {
        let resolver: Resolver
        @StateObject var state = StateModel()

        var body: some View {
            SettingsScreen("Support") {
                SettingsGroup(title: "Community Assistance") {
                    supportLink("Trio Discord", url: "https://discord.triodocs.org")
                    supportLink("Trio Facebook", url: "https://facebook.triodocs.org")
                    supportLink("Trio Help Guide", url: "https://triodocs.org/")
                }

                SettingsGroup(title: "Troubleshooting & Concerns") {
                    NavigationLink {
                        SettingsScreen("App Logs") {
                            SettingsGroup {
                                LogShareRow(
                                    title: "App Logs",
                                    footnote: "Save the file or send it to someone helping you on Discord or Facebook. Contains glucose, insulin and carbs; passwords and serial numbers are removed.",
                                    kinds: state.logKinds,
                                    logExport: state.logExport
                                )
                            }
                        }
                    } label: {
                        Text("App Logs")
                    }
                    .settingsAnchor("App Logs")
                    supportLink("Report a Problem", url: "https://github.com/nightscout/Trio/issues/new/choose")
                }

                SettingsGroup(title: "Analytics") {
                    SettingsLinkRow(title: "Anonymized Sharing", destination: .appDiagnostics)
                }
            }
            .onAppear(perform: configureView)
        }

        private func supportLink(_ title: String, url: String) -> some View {
            SwiftUI.Link(title.localized, destination: URL(string: url)!)
                .tint(Color.tabBar)
                .settingsAnchor(title)
        }
    }

    struct ReleaseNotesView: View {
        @ObservedObject private var service = ReleaseNotesService.shared

        var body: some View {
            Group {
                if service.releases.isEmpty {
                    SettingsScreen("Release Notes") {
                        SettingsGroup {
                            Text("Release notes are unavailable.")
                        }
                    }
                } else {
                    ReleaseNotesListView(releases: service.releases)
                }
            }
            .task { await service.load() }
        }
    }
}
