import SwiftUI
import Swinject
import UIKit
import UserNotifications

struct NotificationsView: View {
    let resolver: Resolver

    @State private var notificationsDisabled = false
    @State private var showAlert = false
    @State private var showSnoozeSheet = false

    var body: some View {
        SettingsPage {
            Section {
                NavigationLink(value: Screen.settingsNotificationPermissions) {
                    HStack {
                        Text("Permissions")
                        if notificationsDisabled {
                            Spacer()
                            Image(systemName: "exclamationmark.circle.fill")
                                .foregroundStyle(.red)
                                .accessibilityLabel(Text("Notifications are disabled"))
                        }
                    }
                }
            }
            .settingsCard()

            Section {
                NavigationLink("System Alerts", value: Screen.settingsSystemAlerts)
                NavigationLink("Glucose Alerts", value: Screen.glucoseAlerts)
            }
            .settingsCard()

            Section {
                NavigationLink("Live Activity", value: Screen.liveActivitySettings)
                NavigationLink("Calendar Events", value: Screen.calendarEventSettings)
            }
            .settingsCard()

            Section {
                Button("Snooze All Alarms", systemImage: "zzz") {
                    showSnoozeSheet = true
                }
                NavigationLink("Day & Night Windows", value: Screen.alarmWindows)
            }
            .settingsCard()
        }
        .onReceive(resolver.resolve(AlertPermissionsChecker.self)!.$notificationsDisabled) { disabled in
            if notificationsDisabled != disabled {
                notificationsDisabled = disabled
                showAlert = disabled
            }
        }
        .alert("Notifications are Required", isPresented: $showAlert) {
            Button("OK", role: .cancel) {}
        } message: {
            Text(
                "Please authorize notifications by tapping 'Open iOS Settings' > 'Notifications' and enable 'Allow Notifications' for 'Notification Center' and 'Banners' Alerts."
            )
        }
        .sheet(isPresented: $showSnoozeSheet) {
            SnoozeAlertsSheetView(resolver: resolver, isPresented: $showSnoozeSheet)
        }
        .navigationTitle("Notifications")
    }
}

extension Settings {
    struct NotificationPermissionsView: View {
        @Environment(\.scenePhase) private var scenePhase
        @Environment(\.openURL) private var openURL
        @State private var settings: UNNotificationSettings?

        var body: some View {
            SettingsPage {
                Section {
                    if let settings {
                        permission("Notifications", settings.alertSetting)
                        permission("Time Sensitive", settings.timeSensitiveSetting)
                        permission("Critical Alerts", settings.criticalAlertSetting)
                    } else {
                        ProgressView()
                    }
                }
                .settingsCard()

                Section {
                    Button("Open Notification Permissions") {
                        if let url = URL(string: UIApplication.openNotificationSettingsURLString) {
                            openURL(url)
                        }
                    }
                }
                .settingsCard()
            }
            .navigationTitle("Permissions")
            .task(id: scenePhase) {
                guard scenePhase == .active else { return }
                settings = await UNUserNotificationCenter.current().notificationSettings()
            }
        }

        private func permission(_ title: LocalizedStringKey, _ setting: UNNotificationSetting) -> some View {
            let value: Text
            switch setting {
            case .enabled: value = Text("Enabled").foregroundStyle(.green)
            case .disabled: value = Text("Disabled").foregroundStyle(.red)
            default: value = Text("Unavailable")
            }
            return SettingsRow(title: title, value: value)
        }
    }
}
