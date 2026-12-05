import SwiftUI
import UIKit

private enum CaregiverAccess: String, Codable, CaseIterable {
    case view = "View"
    case edit = "View and Edit"
    case deliver = "View, Edit, and Deliver"
}

private struct CaregiverDraft: Codable, Identifiable {
    var id = UUID()
    var name = ""
    var access: CaregiverAccess = .view
    var pairingCode: String?
}

extension Settings {
    struct CaregiversView: View {
        let units: GlucoseUnits
        @AppStorage("settingsRemoteCareDraft") private var remoteCare = false
        @AppStorage("settingsCaregiverDrafts") private var data = Data()
        @AppStorage("settingsCaregiverEmergencyDraft") private var emergency = false
        @State private var editing: CaregiverDraft?

        var body: some View {
            SettingsScreen("Caregivers") {
                SettingsGroup(
                    description: "Allow trusted caregivers to remotely view Trio activity, edit settings, or deliver insulin.",
                    help: .init(
                        title: "Remote Care",
                        detail: "Remote Care changes are saved as drafts. No remote access is granted."
                    )
                ) {
                    SettingsToggleRow("Remote Care", isOn: $remoteCare)
                }
                SettingsGroup(title: "Remote Caregivers", description: "Caregiver changes are saved as drafts.") {
                    ForEach(caregivers) { caregiver in
                        Button { editing = caregiver } label: {
                            SettingsField(title: caregiver.name, value: caregiver.access.rawValue.localized, accessory: .chevron)
                        }
                        .buttonStyle(.plain)
                    }
                    Button {
                        editing = CaregiverDraft()
                    } label: {
                        Text("Add New Caregiver").foregroundStyle(SettingsColors.accent).settingsRowSurface()
                    }
                    .buttonStyle(.plain)
                    .settingsAnchor("Add New Caregiver")
                }
                SettingsGroup(
                    title: "Safety",
                    description: "Configure an Emergency Alert to automatically notify trusted caregivers or emergency contacts when glucose falls below a set safety limit.",
                    help: .init(
                        title: "Emergency Alert",
                        detail: "Emergency Alert settings are saved as drafts. They do not notify any contacts."
                    )
                ) {
                    NavigationLink {
                        EmergencyAlertEditor(units: units, enabled: $emergency)
                    } label: {
                        SettingsField(
                            title: "Emergency Alert",
                            value: emergency ? String(localized: "Enabled") : String(localized: "Disabled"),
                            accessory: .chevron
                        )
                    }
                    .buttonStyle(.plain)
                    .settingsAnchor("Emergency Alert")
                }
            }
            .sheet(item: $editing) { caregiver in
                CaregiverEditor(caregiver: caregiver, isNew: !caregivers.contains { $0.id == caregiver.id }) { saved in
                    var next = caregivers
                    if let index = next.firstIndex(where: { $0.id == saved.id }) {
                        next[index] = saved
                    } else {
                        next.append(saved)
                    }
                    if let encoded = try? JSONEncoder().encode(next) { data = encoded }
                }
            }
        }

        private var caregivers: [CaregiverDraft] {
            (try? JSONDecoder().decode([CaregiverDraft].self, from: data)) ?? []
        }
    }
}

private struct CaregiverEditor: View {
    let isNew: Bool
    let save: (CaregiverDraft) -> Void
    @State private var caregiver: CaregiverDraft
    @State private var visible = false
    @Environment(\.dismiss) private var dismiss

    init(caregiver: CaregiverDraft, isNew: Bool, save: @escaping (CaregiverDraft) -> Void) {
        _caregiver = State(initialValue: caregiver)
        self.isNew = isNew
        self.save = save
    }

    var body: some View {
        SettingsScreen(isNew ? "Add New Caregiver" : "Caregiver", close: { dismiss() }, action: .done {
            caregiver.name = caregiver.name.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !caregiver.name.isEmpty else { return }
            save(caregiver)
            dismiss()
        }) {
            SettingsGroup {
                SettingsTextRow(title: "Name", value: $caregiver.name)
                SettingsWheelRow(title: "Access", selection: $caregiver.access, choices: CaregiverAccess.allCases) {
                    $0.rawValue.localized
                }
            }
            SettingsGroup(description: "A draft pairing code cannot grant access to Trio.") {
                if let code = caregiver.pairingCode {
                    HStack {
                        VStack(alignment: .leading, spacing: 4) {
                            Text("Caregiver Pairing Code")
                            if visible { Text(code).font(.body.monospaced()) }
                        }
                        Spacer()
                        Button(visible ? "Hide" : "Show", systemImage: visible ? "eye" : "eye.slash") {
                            visible.toggle()
                        }
                        .labelStyle(.iconOnly)
                        .frame(minWidth: 44, minHeight: 44)
                    }
                    .settingsRowSurface()
                    HStack {
                        Button("Delete", role: .destructive) {
                            caregiver.pairingCode = nil
                            visible = false
                        }
                        .frame(maxWidth: .infinity, minHeight: 44)
                        .buttonStyle(.bordered)
                        Button("Copy") {
                            UIPasteboard.general.setItems(
                                [[UIPasteboard.typeAutomatic: code]],
                                options: [.localOnly: true, .expirationDate: Date.now.addingTimeInterval(120)]
                            )
                        }
                        .frame(maxWidth: .infinity, minHeight: 44)
                        .buttonStyle(.borderedProminent)
                    }
                    .settingsRowSurface()
                } else {
                    Button("Caregiver Pairing Code", systemImage: "plus.circle") {
                        caregiver.pairingCode = String(UUID().uuidString.prefix(8))
                    }
                    .buttonStyle(.plain)
                    .foregroundStyle(SettingsColors.accent)
                    .settingsRowSurface()
                }
            }
        }
    }
}

private struct EmergencyAlertEditor: View {
    let units: GlucoseUnits
    @Binding var enabled: Bool
    @AppStorage("settingsCaregiverEmergencyThresholdDraft") private var threshold: Int?
    @AppStorage("settingsCaregiverEmergencyContactDraft") private var contact = ""

    var body: some View {
        SettingsScreen("Emergency Alert") {
            SettingsGroup(description: "Changes are saved as drafts. No alerts are sent to emergency contacts.") {
                SettingsToggleRow("Emergency Alert", isOn: $enabled)
                SettingsWheelRow(
                    title: "Glucose Threshold",
                    selection: $threshold,
                    choices: [nil] + (40 ... 100).map(Optional.some)
                ) {
                    $0.map { "\(Decimal($0).formatted(for: units)) \(units.rawValue)" } ?? String(localized: "Not Set")
                }
                SettingsTextRow(title: "Emergency Contact", value: $contact)
            }
        }
    }
}
