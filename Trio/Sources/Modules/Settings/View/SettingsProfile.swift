import SwiftUI
import Swinject
import UIKit

extension Settings {
    struct ProfileView: View {
        var body: some View {
            SettingsPage {
                Section {
                    Image(systemName: "person.crop.circle.fill")
                        .font(.largeTitle)
                        .imageScale(.large)
                        .foregroundStyle(.purple)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 8)
                        .accessibilityHidden(true)
                        .listRowBackground(Color.clear)
                        .listRowSeparator(.hidden)
                }

                Section {
                    NavigationLink(value: Screen.settingsPersonalInformation) {
                        Label("Personal Information", systemImage: "person.text.rectangle")
                    }
                    NavigationLink(value: Screen.settingsLanguageUnits) {
                        Label("Language & Units", systemImage: "globe")
                    }
                }
                .settingsCard()

                Section {
                    NavigationLink(value: Screen.statistics) {
                        Label("Statistics", systemImage: "star.hexagon")
                    }
                }
                .settingsCard()

                Section {
                    NavigationLink(value: Screen.settingsBackupRestore) {
                        Label("Backup & Restore", systemImage: "icloud.and.arrow.up")
                    }
                }
                .settingsCard()
            }
            .navigationTitle("Profile")
        }
    }

    struct PersonalInformationView: View {
        var body: some View {
            SettingsPage {
                Section {
                    SettingsUpcomingRow("Name")
                }
                .settingsCard()

                Section {
                    SettingsUpcomingRow("Date of Birth")
                    SettingsUpcomingRow("Height")
                    SettingsUpcomingRow("Weight")
                    SettingsUpcomingRow("Sex")
                } header: {
                    Text("Body Profile").textCase(nil)
                }
                .settingsCard()
            }
            .navigationTitle("Personal Information")
        }
    }

    struct LanguageUnitsView: BaseView {
        let resolver: Resolver
        @StateObject var state = UserInterfaceSettings.StateModel()
        @Environment(\.openURL) private var openURL

        var body: some View {
            SettingsPage {
                Section {
                    Button {
                        if let url = URL(string: UIApplication.openSettingsURLString) {
                            openURL(url)
                        }
                    } label: {
                        SettingsRow(title: "App Language", value: appLanguage.map { Text($0) })
                    }
                    .accessibilityHint(Text("Opens Trio’s settings in iOS"))
                    .settingsSearchTarget(label: String(localized: "App Language"))
                } header: {
                    Text("Language").textCase(nil)
                }
                .settingsCard()

                Section {
                    Picker("Glucose", selection: Binding(get: { state.units }, set: state.setGlucoseUnits)) {
                        ForEach(GlucoseUnits.allCases) { choice in
                            Text(choice.rawValue).tag(choice)
                        }
                    }
                    .settingsSearchTarget(label: String(localized: "Glucose"))
                } header: {
                    Text("Units").textCase(nil)
                }
                .settingsCard()

                Section {
                    Picker("eA1c/GMI", selection: $state.eA1cDisplayUnit) {
                        ForEach(EstimatedA1cDisplayUnit.allCases) { choice in
                            Text(choice.displayName).tag(choice)
                        }
                    }
                    .settingsSearchTarget(label: String(localized: "eA1c/GMI"))
                } header: {
                    Text("Statistics Format").textCase(nil)
                }
                .settingsCard()

                Section {
                    Picker("TIR Bottom Threshold", selection: $state.timeInRangeType) {
                        ForEach(TimeInRangeType.allCases) { choice in
                            Text(choice.displayName(for: state.units)).tag(choice)
                        }
                    }
                    .settingsSearchTarget(label: String(localized: "TIR Bottom Threshold"))
                } footer: {
                    Text("Choose the preferred bottom threshold for Time in Range statistics.")
                }
                .settingsCard()
            }
            .onAppear(perform: configureView)
            .navigationTitle("Language & Units")
            .settingsHighlightScroll()
        }

        private var appLanguage: String? {
            guard let identifier = Bundle.main.preferredLocalizations.first else { return nil }
            return Locale.current.localizedString(forIdentifier: identifier)
        }
    }

    struct BackupRestoreView: View {
        var body: some View {
            SettingsPage {
                Section {
                    SettingsUpcomingRow("Back Up Now")
                    SettingsUpcomingRow("View Backups")
                    SettingsUpcomingRow("Configuration")
                } header: {
                    Text("iCloud Backup").textCase(nil)
                }
                .settingsCard()

                Section {
                    SettingsUpcomingRow("Export Backup File")
                    SettingsUpcomingRow("Import Backup File")
                } header: {
                    Text("Local Backup").textCase(nil)
                }
                .settingsCard()

                Section {
                    NavigationLink("Export Settings", value: Screen.settingsExport)
                }
                .settingsCard()
            }
            .navigationTitle("Backup & Restore")
        }
    }

    struct CaregiversView: View {
        var body: some View {
            SettingsPage {
                Section {
                    SettingsUpcomingRow("Remote Care")
                } footer: {
                    Text("Allow trusted caregivers to remotely view Trio activity, edit settings, or deliver insulin.")
                }
                .settingsCard()

                Section {
                    SettingsUpcomingRow("Add New Caregiver")
                    SettingsUpcomingRow("Caregiver Pairing Code")
                } header: {
                    Text("Remote Caregivers").textCase(nil)
                }
                .settingsCard()

                Section {
                    SettingsUpcomingRow("Emergency Alert")
                } header: {
                    Text("Safety").textCase(nil)
                } footer: {
                    Text(
                        "Configure an Emergency Alert to automatically notify trusted caregivers or emergency contacts when glucose falls below a set safety limit."
                    )
                }
                .settingsCard()

                Section {
                    NavigationLink("Remote Control", value: Screen.remoteControlConfig)
                }
                .settingsCard()
            }
            .navigationTitle("Caregivers")
        }
    }
}
