import LoopKitUI
import SwiftUI
import Swinject

struct DevicesView: View {
    var body: some View {
        SettingsScreen("Devices") {
            SettingsGroup {
                SettingsLinkRow(title: "CGM", destination: .settingsCGM)
                SettingsLinkRow(title: "Insulin Pump", destination: .settingsPump)
            }
            SettingsGroup {
                SettingsLinkRow(title: "Site Tracker", destination: .settingsComingSoon("Site Tracker"))
            }
            SettingsGroup {
                SettingsLinkRow(title: "Smart Watch", destination: .watch)
            }
        }
    }
}

extension Settings {
    struct CGMView: View {
        let resolver: Resolver
        @State private var values: SettingsValues

        @AppStorage("settingsErraticCGMDraft") private var erratic = true
        @AppStorage("settingsSuddenRiseDraft") private var sudden = true
        @AppStorage("settingsRaiseTargetDraft") private var raiseTarget: Int?
        @AppStorage("settingsRiseThresholdDraft") private var riseThreshold: Int?

        init(resolver: Resolver) {
            self.resolver = resolver
            _values = State(initialValue: SettingsValues(resolver: resolver))
        }

        var body: some View {
            SettingsScreen("CGM") {
                SettingsGroup(title: "Connected Device") {
                    NavigationLink(value: Screen.settingsCGMConnection) {
                        DeviceSettingsCard(
                            title: cgmTitle,
                            symbol: "sensor.tag.radiowaves.forward.fill",
                            image: nil
                        )
                    }
                    .buttonStyle(.plain)
                }
                SettingsGroup(
                    title: "CGM Reliability",
                    description: "Smooth your CGM readings to reduce erratic jumps and better reflect natural glucose trends.",
                    help: .init(
                        title: "Smooth CGM Readings",
                        detail: "Smooth your CGM readings to reduce erratic jumps and better reflect natural glucose trends."
                    )
                ) {
                    SettingsToggleRow("Smooth CGM Readings", isOn: values.setting(\.smoothGlucose))
                }
                SettingsGroup(
                    description: "Raise the glucose target when CGM readings are erratic to help prevent excess insulin delivery caused by unreliable high readings.",
                    help: .init(
                        title: "Erratic CGM → Raise Target",
                        detail: "The toggle and Raise Target value are saved as a draft. Existing CGM safeguards continue to run."
                    )
                ) {
                    SettingsToggleRow("Erratic CGM → Raise Target", isOn: $erratic)
                    SettingsWheelRow(
                        title: "Raise Target",
                        selection: Binding(get: {
                            raiseTarget ?? NSDecimalNumber(decimal: (values.preferences.noisyCGMTargetMultiplier - 1) * 100)
                                .intValue
                        }, set: { raiseTarget = $0 }),
                        choices: Array(stride(from: 0, through: 100, by: 5)), label: increaseLabel
                    )
                    .disabled(!erratic)
                }
                SettingsGroup(
                    description: "Pause Auto Boluses when CGM readings rise unusually fast to help prevent excess insulin delivery caused by unreliable high readings.",
                    help: .init(
                        title: "Sudden Rise → Pause AB",
                        detail: "The toggle and Rise Threshold value are saved as a draft. Existing CGM safeguards continue to run."
                    )
                ) {
                    SettingsToggleRow("Sudden Rise → Pause AB", isOn: $sudden)
                    SettingsWheelRow(
                        title: "Rise Threshold",
                        selection: Binding(get: {
                            riseThreshold ?? NSDecimalNumber(decimal: values.preferences.maxDeltaBGthreshold * 100).intValue
                        }, set: { riseThreshold = $0 }),
                        choices: Array(stride(from: 10, through: 40, by: 5)), label: increaseLabel
                    )
                    .disabled(!sudden)
                }
                Text("Erratic CGM and Sudden Rise changes are saved as drafts.")
                    .font(.footnote).foregroundStyle(.secondary)
            }
            .onAppear {
                values.refresh()
            }
        }

        private var cgmTitle: String {
            switch values.settings.cgm {
            case .none: return String(localized: "Add CGM")
            case .plugin:
                return DeviceCatalog.cgmModels.first { $0.id == values.settings.cgmPluginIdentifier }?.displayName
                    ?? values.settings.cgm.displayName
            default: return values.settings.cgm.displayName
            }
        }

        private func increaseLabel(_ percent: Int) -> String {
            (Double(percent) / 100).formatted(.percent.sign(strategy: .always()))
        }
    }

    struct PumpView: View {
        let resolver: Resolver
        @State private var values: SettingsValues
        @State private var pump: PumpDisplayState?
        @AppStorage("settingsPumpConcentrationDraft") private var concentration: Int?
        @State private var showAutoUnsuspend = false

        init(resolver: Resolver) {
            self.resolver = resolver
            _values = State(initialValue: SettingsValues(resolver: resolver))
        }

        var body: some View {
            SettingsScreen("Insulin Pump") {
                SettingsGroup(title: "Connected Device") {
                    NavigationLink(value: Screen.pumpConfig) {
                        DeviceSettingsCard(
                            title: pump?.name ?? String(localized: "Add Pump"),
                            symbol: "cross.case",
                            image: pump?.image
                        )
                    }
                    .buttonStyle(.plain)
                }
                SettingsGroup(title: "Insulin") {
                    SettingsLinkRow(
                        title: "Type", destination: .pumpConfig,
                        value: resolver.resolve(APSManager.self)?.pumpManager?.status.insulinType?.brandName
                    )
                    SettingsWheelRow(
                        title: "Concentration",
                        selection: Binding(get: {
                            concentration ?? NSDecimalNumber(decimal: values.settings.insulinConcentration * 100).intValue
                        }, set: { concentration = $0 }),
                        choices: [100, 200], label: { String(localized: "U-\($0)") }
                    )
                }
                Text("Concentration changes are saved as drafts.")
                    .font(.footnote).foregroundStyle(.secondary)
                SettingsGroup(
                    title: "Pump",
                    description: "Trio will automatically un-suspend your pump after a manual 0 U/hr temporary basal rate expires.",
                    help: .init(
                        title: "Auto Un-Suspend Pump",
                        detail: "Trio will automatically un-suspend your pump after a manual 0 U/hr temporary basal rate expires."
                    )
                ) {
                    Button { showAutoUnsuspend = true } label: {
                        SettingsField(
                            title: "Auto Un-Suspend Pump",
                            value: values.preferences.unsuspendIfNoTemp
                                ? String(localized: "Enabled") : String(localized: "Disabled"),
                            accessory: .chevron
                        )
                    }
                    .buttonStyle(.plain)
                    .settingsAnchor("Auto Un-Suspend Pump")
                }
            }
            .onAppear {
                values.refresh()
            }
            .onReceive(resolver.resolve(APSManager.self)!.pumpDisplayState.receive(on: DispatchQueue.main)) {
                pump = $0
            }
            .sheet(isPresented: $showAutoUnsuspend) {
                SettingsScreen("Auto Un-Suspend Pump", close: { showAutoUnsuspend = false }) {
                    SettingsGroup {
                        SettingsToggleRow("Auto Un-Suspend Pump", isOn: values.preference(\.unsuspendIfNoTemp))
                    }
                }
                .presentationDetents([.medium])
            }
        }
    }
}

private struct DeviceSettingsCard: View {
    let title: String
    let symbol: String
    let image: UIImage?

    var body: some View {
        HStack {
            Text(title).font(.headline)
            Spacer()
            if let image {
                Image(uiImage: image)
                    .resizable()
                    .scaledToFit()
                    .frame(width: 58, height: 52)
                    .accessibilityHidden(true)
            } else {
                Image(systemName: symbol).accessibilityHidden(true)
            }
        }
        .foregroundStyle(SettingsColors.accent)
        .frame(minHeight: 72)
        .padding(.horizontal, 18)
        .settingsRowSurface()
    }
}
