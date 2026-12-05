import SwiftUI
import Swinject
import UIKit
import UniformTypeIdentifiers

extension Settings {
    struct ProfileView: View {
        @AppStorage("settingsProfileName") private var name = ""

        var body: some View {
            SettingsScreen("Profile") {
                VStack(spacing: 8) {
                    ProfileAvatar(name: name, size: 92)
                    if !name.isEmpty {
                        Text(name).font(.title2.bold()).multilineTextAlignment(.center)
                    }
                }
                .frame(maxWidth: .infinity)
                SettingsGroup {
                    SettingsLinkRow(
                        title: "Personal Information",
                        destination: .settingsPersonalInformation,
                        symbol: "person.text.rectangle"
                    )
                    SettingsLinkRow(title: "Language & Units", destination: .settingsLanguageUnits, symbol: "globe")
                }
                SettingsGroup {
                    SettingsLinkRow(title: "Statistics", destination: .statistics, symbol: "star.hexagon")
                }
                SettingsGroup {
                    SettingsLinkRow(title: "Backup & Restore", destination: .settingsBackupRestore, symbol: "icloud.and.arrow.up")
                }
            }
        }
    }

    struct PersonalInformationView: View {
        let resolver: Resolver
        @Environment(\.scenePhase) private var scenePhase
        @AppStorage("settingsProfileName") private var name = ""
        @AppStorage("settingsProfileBirthDateDraft") private var date: Double?
        @AppStorage("settingsProfileHeightDraft") private var height: Int?
        @AppStorage("settingsProfileWeightDraft") private var weight: Int?
        @AppStorage("settingsProfileSexDraft") private var sex = ""
        @State private var nameDraft = ""
        @State private var editingName = false
        @State private var unlocked = false
        @State private var unlockError = false

        var body: some View {
            SettingsScreen("Personal Information") {
                SettingsGroup {
                    Button {
                        nameDraft = name
                        editingName = true
                    } label: {
                        SettingsField(title: "Name", value: name.isEmpty ? nil : name, accessory: .chevron)
                    }
                    .buttonStyle(.plain)
                    .settingsAnchor("Name")
                }
                SettingsGroup(
                    title: "Body Profile",
                    description: "Body Profile gives Trio additional context to better tailor the app and algorithm to your individual needs. This screen is passcode protected to help preserve your privacy.",
                    help: .init(title: "Body Profile", detail: "Body Profile changes are saved as drafts on this device.")
                ) {
                    if unlocked {
                        DatePicker("Date of Birth", selection: birthDate, in: ...Date.now, displayedComponents: .date)
                            .datePickerStyle(.compact)
                            .settingsRowSurface()
                            .settingsAnchor("Date of Birth")
                        SettingsWheelRow(
                            title: "Height",
                            selection: $height,
                            choices: [nil] + (12 ... 96).map(Optional.some),
                            label: heightLabel
                        )
                        SettingsWheelRow(title: "Weight", selection: $weight, choices: [nil] + (5 ... 700).map(Optional.some)) {
                            $0.map { String(localized: "\($0) lbs") } ?? String(localized: "Not Set")
                        }
                        SettingsWheelRow(title: "Sex", selection: $sex, choices: ["", "Female", "Male", "Intersex"]) {
                            $0.isEmpty ? String(localized: "Not Set") : $0.localized
                        }
                    } else {
                        Button {
                            Task {
                                do {
                                    unlocked = try await resolver.resolve(UnlockManager.self)?.unlock() ?? false
                                } catch {
                                    unlockError = true
                                }
                            }
                        } label: {
                            SettingsField(title: "Unlock Body Profile", symbol: "lock", accessory: .chevron)
                        }
                        .buttonStyle(.plain)
                        .settingsAnchor("Unlock Body Profile")
                    }
                }
            }
            .onChange(of: scenePhase) { _, phase in
                if phase == .background { unlocked = false }
            }
            .alert("Body Profile Locked", isPresented: $unlockError) {
                Button("OK", role: .cancel) {}
            } message: {
                Text("Use your device passcode to access Body Profile.")
            }
            .sheet(isPresented: $editingName) {
                SettingsScreen("Name", close: { editingName = false }, action: .done {
                    name = nameDraft.trimmingCharacters(in: .whitespacesAndNewlines)
                    editingName = false
                }) {
                    SettingsGroup {
                        SettingsTextRow(title: "Name", value: $nameDraft).textContentType(.name)
                    }
                }
                .presentationDetents([.medium])
            }
        }

        private var birthDate: Binding<Date> {
            Binding(
                get: {
                    date.map(Date.init(timeIntervalSince1970:)) ?? Calendar.current
                        .date(from: DateComponents(year: 2000, month: 1, day: 1)) ?? Date.now },
                set: { date = $0.timeIntervalSince1970 }
            )
        }

        private func heightLabel(_ inches: Int?) -> String {
            guard let inches else { return String(localized: "Not Set") }
            return String(localized: "\(inches / 12) ft \(inches % 12) in")
        }
    }

    struct LanguageUnitsView: BaseView {
        let resolver: Resolver
        @StateObject var state = UserInterfaceSettings.StateModel()
        @Environment(\.openURL) private var openURL

        var body: some View {
            SettingsScreen("Language & Units") {
                SettingsGroup(title: "Language") {
                    Button {
                        if let url = URL(string: UIApplication.openSettingsURLString) { openURL(url) }
                    } label: {
                        SettingsField(title: "App Language", value: appLanguage, accessory: .chevron)
                    }
                    .buttonStyle(.plain)
                    .accessibilityHint(Text("Opens Trio’s settings in iOS"))
                    .settingsAnchor("App Language")
                }
                SettingsGroup(title: "Units") {
                    SettingsWheelRow(
                        title: "Glucose", selection: Binding(get: { state.units }, set: state.setGlucoseUnits),
                        choices: GlucoseUnits.allCases, label: { $0.rawValue }
                    )
                }
                SettingsGroup(title: "Statistics Format") {
                    SettingsWheelRow(
                        title: "eA1c/GMI",
                        selection: $state.eA1cDisplayUnit,
                        choices: EstimatedA1cDisplayUnit.allCases
                    ) {
                        $0.displayName
                    }
                }
                SettingsGroup(
                    description: "Choose the preferred bottom threshold for Time in Range statistics.",
                    help: .init(
                        title: "TIR Bottom Threshold",
                        detail: "Choose the preferred bottom threshold for Time in Range statistics."
                    )
                ) {
                    SettingsWheelRow(
                        title: "TIR Bottom Threshold",
                        selection: $state.timeInRangeType,
                        choices: TimeInRangeType.allCases
                    ) {
                        $0.displayName(for: state.units)
                    }
                }
            }
            .onAppear(perform: configureView)
        }

        private var appLanguage: String? {
            guard let identifier = Bundle.main.preferredLocalizations.first else { return nil }
            return Locale.current.localizedString(forIdentifier: identifier)
        }
    }

    struct BackupRestoreView: View {
        @State private var pending: BackupAction?
        @State private var showImporter = false
        @State private var selectedFile: String?

        enum BackupAction: String, Identifiable {
            case backup = "Back Up Now"
            case export = "Export Backup File"

            var id: Self { self }
        }

        var body: some View {
            SettingsScreen("Backup & Restore") {
                SettingsGroup(title: "iCloud Backup") {
                    backupButton("Back Up Now") { pending = .backup }
                }
                SettingsGroup {
                    SettingsLinkRow(title: "View Backups", destination: .settingsBackupList)
                }
                SettingsGroup {
                    SettingsLinkRow(title: "Configuration", destination: .settingsBackupConfiguration)
                }
                SettingsGroup(title: "Local Backup") {
                    backupButton("Export Backup File") { pending = .export }
                    backupButton("Import Backup File") { showImporter = true }
                }
            }
            .fileImporter(isPresented: $showImporter, allowedContentTypes: [.data]) { result in
                if case let .success(url) = result { selectedFile = url.lastPathComponent }
            }
            .alert(item: $pending) { action in
                Alert(
                    title: Text(action.rawValue.localized),
                    message: Text("Backup file creation is unavailable in this version.")
                )
            }
            .alert("Import Backup File", isPresented: Binding(
                get: { selectedFile != nil }, set: { if !$0 { selectedFile = nil } }
            )) {
                Button("OK", role: .cancel) {}
            } message: {
                if let selectedFile { Text("Selected \(selectedFile). Backup restore is unavailable in this version.") }
            }
        }

        private func backupButton(_ title: String, action: @escaping () -> Void) -> some View {
            Button(action: action) {
                Text(title.localized).foregroundStyle(SettingsColors.accent).settingsRowSurface()
            }
            .buttonStyle(.plain)
            .settingsAnchor(title)
        }
    }

    struct BackupListView: View {
        var body: some View {
            SettingsScreen("View Backups") {
                ContentUnavailableView(
                    "No Backups",
                    systemImage: "icloud",
                    description: Text("iCloud backup is unavailable in this version.")
                )
            }
        }
    }

    struct BackupConfigurationView: View {
        @AppStorage("settingsAutomaticBackupDraft") private var automatic = false
        @AppStorage("settingsBackupFrequencyDraft") private var frequency = "Daily"

        var body: some View {
            SettingsScreen("Configuration") {
                SettingsGroup(description: "Configuration changes are saved as drafts.") {
                    SettingsToggleRow("Automatic Backup", isOn: $automatic)
                    SettingsWheelRow(title: "Frequency", selection: $frequency, choices: ["Daily", "Weekly"]) { $0.localized }
                        .disabled(!automatic)
                }
            }
        }
    }
}

struct ProfileAvatar: View {
    let name: String
    let size: CGFloat

    var body: some View {
        let initials = name.split(whereSeparator: \.isWhitespace).prefix(2).compactMap(\.first)
        Group {
            if initials.isEmpty {
                Image(systemName: "person.fill")
            } else {
                Text(String(initials).uppercased())
            }
        }
        .font(.system(size: size * 0.44, weight: .semibold))
        .foregroundStyle(.purple)
        .frame(width: size, height: size)
        .background(Color.purple.opacity(0.2), in: Circle())
        .accessibilityHidden(true)
    }
}
