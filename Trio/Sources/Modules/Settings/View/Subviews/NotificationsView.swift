import SwiftUI
import Swinject
import UIKit
import UserNotifications

struct NotificationsView: View {
    let resolver: Resolver
    @State private var notificationsDisabled = false

    var body: some View {
        SettingsScreen("Notifications") {
            SettingsGroup {
                SettingsLinkRow(
                    title: "Permissions", destination: .settingsNotificationPermissions,
                    value: notificationsDisabled ? String(localized: "Disabled") : nil
                )
            }
            SettingsGroup {
                SettingsLinkRow(title: "System Alerts", destination: .settingsSystemAlerts)
                SettingsLinkRow(title: "Glucose Alerts", destination: .settingsGlucoseAlerts)
            }
            SettingsGroup {
                SettingsLinkRow(title: "Live Activity", destination: .liveActivitySettings)
            }
        }
        .onReceive(resolver.resolve(AlertPermissionsChecker.self)!.$notificationsDisabled) {
            notificationsDisabled = $0
        }
    }
}

extension Settings {
    struct NotificationPermissionsView: View {
        @Environment(\.scenePhase) private var scenePhase
        @Environment(\.openURL) private var openURL
        @State private var settings: UNNotificationSettings?

        var body: some View {
            SettingsScreen("Permissions") {
                SettingsGroup {
                    if let settings {
                        permission("Notifications", settings.alertSetting)
                        permission("Time Sensitive", settings.timeSensitiveSetting)
                        permission("Critical Alerts", settings.criticalAlertSetting)
                    } else {
                        ProgressView().settingsRowSurface()
                    }
                }
                SettingsGroup {
                    Button {
                        if let url = URL(string: UIApplication.openNotificationSettingsURLString) {
                            openURL(url)
                        }
                    } label: {
                        SettingsField(title: "Open Notification Permissions", accessory: .chevron)
                    }
                    .buttonStyle(.plain)
                }
            }
            .task(id: scenePhase) {
                guard scenePhase == .active else { return }
                settings = await UNUserNotificationCenter.current().notificationSettings()
            }
        }

        private func permission(_ title: String, _ setting: UNNotificationSetting) -> some View {
            let value: String
            switch setting {
            case .enabled: value = String(localized: "Enabled")
            case .disabled: value = String(localized: "Disabled")
            default: value = String(localized: "Unavailable")
            }
            return SettingsField(title: title, value: value)
        }
    }
}
