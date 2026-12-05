import SwiftUI

extension Settings {
    struct SystemAlertsView: View {
        var body: some View {
            SettingsPage {
                alertGroup("Urgent Alerts", delivery: "Urgent Alerts")
                alertGroup("Standard Alerts", delivery: "Standard Alerts")

                Section {
                    NavigationLink("Device Alarms", value: Screen.deviceAlarms)
                }
                .settingsCard()
            }
            .navigationTitle("System Alerts")
        }

        private func alertGroup(_ title: LocalizedStringKey, delivery: String) -> some View {
            Section {
                SettingsUpcomingRow("Algorithm")
                SettingsUpcomingRow("Insulin Pump")
                SettingsUpcomingRow("CGM")
                NavigationLink("Delivery") {
                    AlertDeliveryPreview(group: delivery)
                }
            } header: {
                Text(title).textCase(nil)
            }
            .settingsCard()
        }
    }

    struct AlertProfilePreview: View {
        var body: some View {
            SettingsPage {
                Section("Name") {
                    SettingsUpcomingRow("Name")
                }
                .settingsCard()

                Section("Schedule") {
                    NavigationLink("Schedule") { AlertSchedulePreview() }
                }
                .settingsCard()

                Section("Glucose Alerts") {
                    ForEach(["Urgent Low", "Low", "High", "Urgent Low Soon", "Falling Fast"], id: \.self) { alert in
                        NavigationLink(alert.localized) { GlucoseAlertPreview(alert: alert) }
                    }
                }
                .settingsCard()
            }
            .navigationTitle("Edit Profile")
        }
    }

    private struct AlertSchedulePreview: View {
        var body: some View {
            SettingsPage {
                Section {
                    SettingsUpcomingRow("Time")
                    SettingsUpcomingRow("Location")
                    SettingsUpcomingRow("Start")
                    SettingsUpcomingRow("End")
                    SettingsUpcomingRow("Repeat")
                } footer: {
                    Text("Automatically activate this profile at a scheduled time or location.")
                }
                .settingsCard()
            }
            .navigationTitle("Schedule")
        }
    }

    private struct GlucoseAlertPreview: View {
        let alert: String

        var body: some View {
            SettingsPage {
                Section {
                    NavigationLink(alert.localized) { SettingsComingSoonView(title: alert.localized) }
                }
                .settingsCard()

                Section {
                    NavigationLink("Delivery") { AlertDeliveryPreview(group: alert) }
                    NavigationLink("Sound") { AlertSoundPreview() }
                    SettingsUpcomingRow("Alert Snooze")
                }
                .settingsCard()
            }
            .navigationTitle(alert == "Low" ? String(localized: "Low Glucose Alert") : alert.localized)
        }
    }

    private struct AlertDeliveryPreview: View {
        let group: String

        var body: some View {
            SettingsPage {
                Section {
                    SettingsUpcomingRow("Time Sensitive")
                    SettingsUpcomingRow("Critical")
                    SettingsUpcomingRow("Alarm")
                } header: {
                    Text(group.localized).textCase(nil)
                }
                .settingsCard()
            }
            .navigationTitle("Delivery")
        }
    }

    private struct AlertSoundPreview: View {
        var body: some View {
            SettingsPage {
                Section {
                    SettingsUpcomingRow("Sound Always")
                    SettingsUpcomingRow("Vibrate Always")
                    SettingsUpcomingRow("Match Phone")
                    SettingsUpcomingRow("Sound")
                }
                .settingsCard()
            }
            .navigationTitle("Sound or Vibrate")
        }
    }
}
