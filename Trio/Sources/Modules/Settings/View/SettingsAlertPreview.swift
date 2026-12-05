import SwiftUI

private enum SettingsAlertKind: String, CaseIterable, Codable, Identifiable {
    case urgentLow
    case low
    case high
    case urgentLowSoon
    case fallingFast

    var id: Self { self }
    var title: String {
        switch self {
        case .urgentLow: return "Urgent Low"
        case .low: return "Low"
        case .high: return "High"
        case .urgentLowSoon: return "Urgent Low Soon"
        case .fallingFast: return "Falling Fast"
        }
    }

    var editorTitle: String {
        switch self {
        case .urgentLow: return "Urgent Low Glucose Alert"
        case .low: return "Low Glucose Alert"
        case .high: return "High Glucose Alert"
        case .fallingFast,
             .urgentLowSoon: return title
        }
    }

    var storedThreshold: Int? {
        switch self {
        case .urgentLow: return Int(truncating: GlucoseAlertType.urgentLow.defaultThresholdMgDL as NSDecimalNumber)
        case .low: return Int(truncating: GlucoseAlertType.low.defaultThresholdMgDL as NSDecimalNumber)
        case .high: return Int(truncating: GlucoseAlertType.high.defaultThresholdMgDL as NSDecimalNumber)
        case .fallingFast,
             .urgentLowSoon: return nil
        }
    }
}

private enum SettingsAlertDelivery: String, CaseIterable, Codable, Identifiable {
    case timeSensitive
    case critical
    case alarm

    var id: Self { self }
    var title: String {
        switch self {
        case .timeSensitive: return "Time Sensitive"
        case .critical: return "Critical"
        case .alarm: return "Alarm"
        }
    }

    var symbol: String {
        switch self {
        case .timeSensitive: return "clock.fill"
        case .critical: return "exclamationmark.triangle.fill"
        case .alarm: return "alarm.fill"
        }
    }

    var color: Color {
        switch self {
        case .timeSensitive: return .loopYellow
        case .critical: return .loopRed
        case .alarm: return .orange
        }
    }

    var description: String {
        switch self {
        case .timeSensitive:
            return "A momentary banner that appears on screen briefly. Prioritized at the top of Notification Center. Can override Focus, but cannot override Silent mode."
        case .critical:
            return "A persistent banner that remains on screen until dismissed. Creates a more noticeable interruption. Prioritized at the top of Notification Center. Can override Focus and Silent mode."
        case .alarm:
            return "A full screen alarm that continues alerting until dismissed. Can override Focus and Silent mode."
        }
    }
}

private enum SettingsAlertSound: String, CaseIterable, Codable, Identifiable {
    case soundAlways
    case vibrateAlways
    case matchPhone

    var id: Self { self }
    var title: String {
        switch self {
        case .soundAlways: return "Sound Always"
        case .vibrateAlways: return "Vibrate Always"
        case .matchPhone: return "Match Phone"
        }
    }

    var symbol: String {
        switch self {
        case .soundAlways: return "speaker.wave.2.fill"
        case .vibrateAlways: return "speaker.slash.fill"
        case .matchPhone: return "iphone"
        }
    }

    var description: String {
        switch self {
        case .soundAlways: return "This alert will play a sound, even when your phone is set to Silent."
        case .vibrateAlways: return "This alert will vibrate without sound, even when your phone is set to Ring."
        case .matchPhone:
            return "When your phone is set to Ring, this alert will play a sound. When your phone is set to Silent, this alert will vibrate."
        }
    }
}

private struct SettingsAlertDraft: Codable {
    var enabled: Bool
    var threshold: Int?
    var delivery: SettingsAlertDelivery
    var sound = SettingsAlertSound.matchPhone
    var toneFilename: String?
    var snooze = 15

    init(kind: SettingsAlertKind) {
        enabled = kind == .urgentLow || kind == .low
        threshold = kind.storedThreshold
        delivery = kind == .high ? .timeSensitive : .critical
    }

    func summary(units: GlucoseUnits) -> String {
        guard enabled else { return String(localized: "Off") }
        let deliveryName = delivery.title.localized
        return threshold.map { "\(deliveryName)  ·  \($0.formatted(for: units))" } ?? deliveryName
    }
}

private struct SettingsAlertSchedule: Codable {
    enum Kind: String, Codable { case time, location }
    enum Repeat: String, CaseIterable, Codable {
        case once = "Once"
        case daily = "Daily"
        case weekly = "Weekly"
    }

    var kind = Kind.time
    var start = Calendar.current.date(bySettingHour: 7, minute: 30, second: 0, of: .now) ?? .now
    var end = Calendar.current.date(bySettingHour: 22, minute: 0, second: 0, of: .now) ?? .now
    var recurrence = Repeat.weekly
    var days: Set<Int> = [1, 2, 3, 4, 5]
    var place = ""

    var summary: String {
        if kind == .location {
            return place.isEmpty ? String(localized: "Location") : place
        }
        let startTime = start.formatted(date: .omitted, time: .shortened)
        let endTime = end.formatted(date: .omitted, time: .shortened)
        let calendar = Calendar.current
        let startMinute = calendar.component(.hour, from: start) * 60 + calendar.component(.minute, from: start)
        let endMinute = calendar.component(.hour, from: end) * 60 + calendar.component(.minute, from: end)
        let overnight = startMinute > endMinute
        let overnightLabel = String(localized: "(+1 Day)")
        return overnight ? "\(startTime) – \(endTime) \(overnightLabel)" : "\(startTime) – \(endTime)"
    }

    var detail: String {
        if kind == .location { return String(localized: "While at this Location") }
        if recurrence != .weekly { return recurrence.rawValue.localized }
        let labels = Calendar.current.shortWeekdaySymbols
        return days.sorted().map { labels[$0] }.joined(separator: ", ")
    }
}

private struct SettingsAlertProfileDraft: Codable, Identifiable {
    var id = UUID()
    var name = ""
    var enabled = true
    var schedule = SettingsAlertSchedule()
    var alerts: [SettingsAlertKind: SettingsAlertDraft] = [:]

    subscript(kind: SettingsAlertKind) -> SettingsAlertDraft {
        get { alerts[kind] ?? SettingsAlertDraft(kind: kind) }
        set { alerts[kind] = newValue }
    }
}

extension Settings {
    struct GlucoseAlertProfilesView: View {
        let units: GlucoseUnits

        @AppStorage("settingsGlucoseAlertProfileDrafts") private var savedProfiles = Data()
        @State private var editing: SettingsAlertProfileDraft?

        private var profiles: [SettingsAlertProfileDraft] {
            (try? JSONDecoder().decode([SettingsAlertProfileDraft].self, from: savedProfiles)) ?? []
        }

        var body: some View {
            SettingsScreen("Glucose Alerts", action: SettingsNavigationAction(symbol: "plus", label: "Add Profile") {
                editing = SettingsAlertProfileDraft()
            }) {
                SettingsNotice(
                    description: "Profile changes are saved as drafts. Keep your current glucose alerts enabled.",
                    help: SettingsHelp(
                        title: "Glucose Alerts",
                        detail: "Glucose alerts should only be delivered by a single app. Draft profiles do not deliver alerts."
                    )
                )

                if profiles.isEmpty {
                    SettingsGroup(title: "Active Profiles") {
                        Button {
                            editing = SettingsAlertProfileDraft()
                        } label: {
                            SettingsField(title: "Add Profile", symbol: "plus.circle")
                        }
                    }
                } else {
                    profileSection("Active Profiles", enabled: true)
                    profileSection("Disabled Profiles", enabled: false)
                }
            }
            .sheet(item: $editing) { profile in
                AlertProfileEditor(profile: profile, units: units, onSave: upsert) {
                    var remaining = profiles
                    remaining.removeAll { $0.id == profile.id }
                    store(remaining)
                }
            }
        }

        private func profileSection(_ title: String, enabled: Bool) -> some View {
            let matching = profiles.filter { $0.enabled == enabled }
            return ForEach(matching) { profile in
                Section {
                    Toggle(profile.name, isOn: Binding(get: { profile.enabled }, set: { enabled in
                        var updated = profile
                        updated.enabled = enabled
                        upsert(updated)
                    }))
                        .tint(Color.tabBar)
                    Button {
                        editing = profile
                    } label: {
                        VStack(alignment: .leading) {
                            ForEach(SettingsAlertKind.allCases) { kind in
                                SettingsField(title: kind.title, value: profile[kind].summary(units: units))
                            }
                        }
                        .foregroundStyle(.primary)
                    }
                    .accessibilityHint("Opens Edit Profile")
                    Button {
                        editing = profile
                    } label: {
                        SettingsField(
                            title: profile.schedule.summary, value: profile.schedule.detail,
                            symbol: profile.schedule.kind == .time ? "clock" : "location"
                        )
                    }
                    .accessibilityHint("Opens Edit Profile")
                } header: {
                    if profile.id == matching.first?.id { Text(title.localized) }
                }
                .settingsCard()
            }
        }

        private func upsert(_ value: SettingsAlertProfileDraft) {
            var next = profiles
            if let index = next.firstIndex(where: { $0.id == value.id }) {
                next[index] = value
            } else {
                next.append(value)
            }
            store(next)
        }

        private func store(_ value: [SettingsAlertProfileDraft]) {
            if let data = try? JSONEncoder().encode(value) { savedProfiles = data }
        }
    }

    struct SystemAlertsView: View {
        @AppStorage("settingsUrgentDeliveryDraft") private var urgent = SettingsAlertDelivery.alarm
        @AppStorage("settingsStandardDeliveryDraft") private var standard = SettingsAlertDelivery.timeSensitive
        @AppStorage("settingsStandardAlgorithmDraft") private var algorithm = true
        @AppStorage("settingsStandardPumpDraft") private var pump = true
        @AppStorage("settingsStandardCGMDraft") private var cgm = true

        var body: some View {
            SettingsScreen("System Alerts") {
                SettingsNotice(
                    description: "For user safety, urgent System Alerts cannot be turned off.",
                    help: .init(
                        title: "System Alerts",
                        detail: "Delivery choices here are drafts. Current device alarms continue to run."
                    )
                )
                SettingsGroup(
                    title: "Urgent Alerts",
                    description: "Urgent alerts notify you when a crucial system component is not functioning as expected.",
                    help: .init(
                        title: "Urgent Alerts",
                        detail: "Urgent alerts cover problems with the algorithm, insulin pump, and CGM."
                    )
                ) {
                    SettingsToggleRow("Algorithm", isOn: .constant(true)).disabled(true)
                    SettingsToggleRow("Insulin Pump", isOn: .constant(true)).disabled(true)
                    SettingsToggleRow("CGM", isOn: .constant(true)).disabled(true)
                }
                deliveryRow($urgent)
                SettingsGroup(
                    title: "Standard Alerts",
                    description: "Standard alerts notify you about non-urgent system updates, status changes, and expiration reminders.",
                    help: .init(title: "Standard Alerts", detail: "Choose the categories to include in your draft.")
                ) {
                    SettingsToggleRow("Algorithm", isOn: $algorithm)
                    SettingsToggleRow("Insulin Pump", isOn: $pump)
                    SettingsToggleRow("CGM", isOn: $cgm)
                }
                deliveryRow($standard)
            }
        }

        private func deliveryRow(_ value: Binding<SettingsAlertDelivery>) -> some View {
            SettingsGroup {
                NavigationLink {
                    AlertDeliverySettings(selection: value)
                } label: {
                    SettingsField(title: "Delivery", value: value.wrappedValue.title.localized)
                }
            }
        }
    }
}

private struct AlertProfileEditor: View {
    let units: GlucoseUnits
    let onSave: (SettingsAlertProfileDraft) -> Void
    let onDelete: () -> Void
    @Environment(\.dismiss) private var dismiss
    @State private var profile: SettingsAlertProfileDraft
    @State private var showingSchedule = false
    @State private var selectedAlert: SettingsAlertKind?
    @State private var confirmDelete = false
    private let isNew: Bool

    init(
        profile: SettingsAlertProfileDraft,
        units: GlucoseUnits,
        onSave: @escaping (SettingsAlertProfileDraft) -> Void,
        onDelete: @escaping () -> Void
    )
    {
        self.units = units
        self.onSave = onSave
        self.onDelete = onDelete
        _profile = State(initialValue: profile)
        isNew = profile.name.isEmpty
    }

    var body: some View {
        SettingsScreen("Edit Profile", close: { dismiss() }, action: .done(save)) {
            SettingsGroup(title: "Name") {
                SettingsTextRow(title: "Name", value: $profile.name)
            }
            SettingsGroup(title: "Schedule") {
                Button { showingSchedule = true } label: {
                    SettingsField(title: profile.schedule.summary, value: profile.schedule.detail)
                        .foregroundStyle(.primary)
                }
            }
            SettingsGroup(title: "Glucose Alerts") {
                ForEach([SettingsAlertKind.urgentLow, .low, .high]) { alertRow($0) }
            }
            SettingsGroup {
                ForEach([SettingsAlertKind.urgentLowSoon, .fallingFast]) { alertRow($0) }
            }

            if !isNew {
                SettingsGroup {
                    Button("Delete Profile", role: .destructive) { confirmDelete = true }
                }
            }
        }
        .sheet(isPresented: $showingSchedule) {
            AlertScheduleEditor(schedule: profile.schedule) { profile.schedule = $0 }
        }
        .sheet(item: $selectedAlert) { kind in
            GlucoseAlertDraftEditor(kind: kind, alert: profile[kind], units: units) { profile[kind] = $0 }
        }
        .confirmationDialog("Delete Profile?", isPresented: $confirmDelete, titleVisibility: .visible) {
            Button("Delete Profile", role: .destructive) {
                onDelete()
                dismiss()
            }
        }
    }

    private func alertRow(_ kind: SettingsAlertKind) -> some View {
        Button { selectedAlert = kind } label: {
            SettingsField(title: kind.title, value: profile[kind].summary(units: units))
                .foregroundStyle(.primary)
        }
    }

    private func save() {
        profile.name = profile.name.trimmingCharacters(in: .whitespacesAndNewlines)
        if profile.name.isEmpty { profile.name = String(localized: "New Profile") }
        onSave(profile)
        dismiss()
    }
}

private struct AlertScheduleEditor: View {
    let save: (SettingsAlertSchedule) -> Void
    @State private var draft: SettingsAlertSchedule
    @Environment(\.dismiss) private var dismiss

    init(schedule: SettingsAlertSchedule, save: @escaping (SettingsAlertSchedule) -> Void) {
        _draft = State(initialValue: schedule)
        self.save = save
    }

    var body: some View {
        SettingsScreen("Schedule", close: { dismiss() }, action: .done {
            save(draft)
            dismiss()
        }) {
            SettingsNotice(
                description: "Automatically activate this profile at a scheduled time or location.",
                help: .init(title: "Schedule", detail: "Schedule changes remain in the profile draft and do not schedule alarms.")
            )
            Picker("Schedule Type", selection: $draft.kind) {
                Text("Time").tag(SettingsAlertSchedule.Kind.time)
                Text("Location").tag(SettingsAlertSchedule.Kind.location)
            }
            .pickerStyle(.segmented)
            .tint(Color.tabBar)

            switch draft.kind {
            case .time:
                SettingsGroup {
                    DatePicker("Start", selection: $draft.start, displayedComponents: .hourAndMinute)
                    DatePicker("End", selection: $draft.end, displayedComponents: .hourAndMinute)
                }
                SettingsGroup {
                    SettingsMenuRow(
                        title: "Repeat",
                        selection: $draft.recurrence,
                        choices: SettingsAlertSchedule.Repeat.allCases,
                        label: { $0.rawValue.localized }
                    )
                    if draft.recurrence == .weekly { weekdays }
                }
            case .location:
                SettingsGroup(title: "Location") {
                    SettingsTextRow(title: "Location", value: $draft.place)
                }
            }
        }
    }

    private var weekdays: some View {
        let names = Calendar.current.weekdaySymbols
        let labels = Calendar.current.veryShortWeekdaySymbols.enumerated().map { day, symbol in
            (day: day, symbol: symbol, name: names[day])
        }
        return LazyVGrid(columns: [GridItem(.adaptive(minimum: 33))]) {
            ForEach(labels, id: \.day) { day in
                Toggle(isOn: Binding(get: { draft.days.contains(day.day) }, set: { selected in
                    if selected { draft.days.insert(day.day) } else { draft.days.remove(day.day) }
                })) {
                    Text(day.symbol)
                }
                .toggleStyle(.button)
                .tint(Color.tabBar)
                .controlSize(.small)
                .accessibilityLabel(Text(day.name))
            }
        }
    }
}

private struct GlucoseAlertDraftEditor: View {
    let kind: SettingsAlertKind
    let units: GlucoseUnits
    let save: (SettingsAlertDraft) -> Void
    @Environment(\.dismiss) private var dismiss
    @State private var draft: SettingsAlertDraft

    init(kind: SettingsAlertKind, alert: SettingsAlertDraft, units: GlucoseUnits, save: @escaping (SettingsAlertDraft) -> Void) {
        self.kind = kind
        self.units = units
        self.save = save
        _draft = State(initialValue: alert)
    }

    var body: some View {
        SettingsScreen(kind.editorTitle, close: { dismiss() }, action: .done {
            save(draft)
            dismiss()
        }) {
            SettingsGroup {
                if let threshold = kind.storedThreshold {
                    SettingsWheelRow(
                        title: kind.title,
                        selection: Binding<Int?>(
                            get: { draft.enabled ? draft.threshold : nil },
                            set: {
                                draft.enabled = $0 != nil
                                draft.threshold = $0 ?? threshold
                            }
                        ),
                        choices: [nil] + (40 ... 400).map(Optional.some),
                        label: { $0?.formatted(withUnits: units) ?? String(localized: "Off") }
                    )
                } else {
                    SettingsToggleRow(kind.title, isOn: $draft.enabled)
                }
            }
            SettingsGroup {
                NavigationLink {
                    AlertDeliverySettings(selection: Binding(get: { draft.delivery }, set: { choice in
                        draft.delivery = choice
                        if choice == .timeSensitive, draft.sound == .soundAlways { draft.sound = .matchPhone }
                    }))
                } label: {
                    SettingsField(title: "Delivery", value: draft.delivery.title.localized)
                }
                NavigationLink {
                    AlertSoundSettings(
                        kind: kind,
                        delivery: draft.delivery,
                        sound: $draft.sound,
                        toneFilename: $draft.toneFilename
                    )
                } label: {
                    SettingsField(title: "Sound", value: draft.sound.title.localized)
                }
            }
            SettingsGroup(
                description: "How long to wait after the alert is acknowledged before sending another alert.",
                help: .init(title: "Alert Snooze", detail: "This interval starts after the alert is acknowledged.")
            ) {
                SettingsWheelRow(
                    title: "Alert Snooze",
                    selection: $draft.snooze,
                    choices: Array(stride(from: 5, through: 120, by: 5)),
                    label: { String(localized: "\($0) min") }
                )
            }
        }
    }
}

private struct AlertDeliverySettings: View {
    @Binding var selection: SettingsAlertDelivery

    var body: some View {
        SettingsScreen("Delivery") {
            SettingsGroup {
                ForEach(SettingsAlertDelivery.allCases) { item in
                    AlertSelectionRow(
                        title: item.title,
                        description: item.description,
                        symbol: item.symbol,
                        iconColor: item.color,
                        selected: item == selection
                    ) { selection = item }
                }
            }
        }
    }
}

private struct AlertSoundSettings: View {
    let kind: SettingsAlertKind
    let delivery: SettingsAlertDelivery
    @Binding var sound: SettingsAlertSound
    @Binding var toneFilename: String?

    var body: some View {
        SettingsScreen("Sound or Vibrate") {
            SettingsNotice(
                description: "“Sound Always” is not available for Time Sensitive alerts as they cannot override Silent mode.",
                help: .init(title: "Time Sensitive", detail: SettingsAlertDelivery.timeSensitive.description)
            )
            SettingsGroup {
                ForEach(SettingsAlertSound.allCases) { item in
                    AlertSelectionRow(
                        title: item.title,
                        description: item.description,
                        symbol: item.symbol,
                        selected: item == sound
                    ) { sound = item }
                        .disabled(item == .soundAlways && delivery == .timeSensitive)
                }
            }
            if sound != .vibrateAlways {
                SettingsGroup {
                    NavigationLink {
                        SettingsScreen("Sound") {
                            SettingsGroup {
                                SettingsValuePicker(
                                    title: "Sound",
                                    selection: $toneFilename,
                                    choices: [nil] + toneFilenames.map(Optional.some),
                                    label: toneName
                                )
                                .pickerStyle(.inline)
                                .labelsHidden()
                                .tint(Color.tabBar)
                            }
                        }
                    } label: {
                        SettingsField(title: "Sound", value: toneName(toneFilename))
                    }
                }
            }
        }
    }

    private func toneName(_ filename: String?) -> String {
        filename.map(AlarmSoundCatalog.displayName(for:)) ?? String(localized: "Default")
    }

    private var toneFilenames: [String] {
        let scope: AlarmSoundCatalog.Scope?
        switch kind {
        case .urgentLow: scope = .glucose(.urgentLow)
        case .low: scope = .glucose(.low)
        case .high: scope = .glucose(.high)
        case .urgentLowSoon: scope = .glucose(.forecastedLow)
        case .fallingFast: scope = nil
        }
        let entries = (scope.map { AlarmSoundCatalog.themedEntries(for: $0) } ?? []) + AlarmSoundCatalog.genericTones
        return entries.map(\.defaultOption.filename)
    }
}

private struct AlertSelectionRow: View {
    let title: String
    let description: String
    let symbol: String
    var iconColor: Color = .primary
    let selected: Bool
    let select: () -> Void

    @Environment(\.isEnabled) private var isEnabled
    @ScaledMetric(relativeTo: .body) private var checkmarkWidth = 20.0

    var body: some View {
        Button(action: select) {
            HStack(spacing: 12) {
                VStack(alignment: .leading, spacing: 4) {
                    Label {
                        Text(title.localized)
                    } icon: {
                        Image(systemName: symbol)
                            .foregroundStyle(iconColor)
                    }
                    Text(description.localized)
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .frame(maxWidth: .infinity, alignment: .leading)

                Image(systemName: "checkmark")
                    .fontWeight(.semibold)
                    .foregroundStyle(Color.tabBar)
                    .frame(width: checkmarkWidth, alignment: .trailing)
                    .opacity(selected ? 1 : 0)
                    .accessibilityHidden(true)
            }
            .foregroundStyle(.primary)
            .opacity(isEnabled ? 1 : 0.55)
            .contentShape(.rect)
        }
        .accessibilityAddTraits(selected ? .isSelected : [])
    }
}
