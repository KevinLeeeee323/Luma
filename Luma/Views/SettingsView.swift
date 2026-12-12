import SwiftUI

struct SettingsView: View {
    @EnvironmentObject private var preferences: PreferencesStore
    @EnvironmentObject private var displayController: DisplayController
    @State private var importStatus: String?
    @State private var showScheduleDetails = false

    var body: some View {
        TabView {
            displayAndScheduleTab
                .tabItem {
                    Label("Display & Schedule", systemImage: "slider.horizontal.3")
                }

            systemTab
                .tabItem {
                    Label("System", systemImage: "gearshape")
                }
        }
        .padding()
    }

    private var displayAndScheduleTab: some View {
        Form {
            presetsSection

            Section {
                scheduleOverview
            }

            Section("Mode") {
                Picker("Evening schedule", selection: $preferences.settings.schedule.mode) {
                    ForEach(ScheduleMode.allCases) { mode in
                        Text(mode.title).tag(mode)
                    }
                }
                .pickerStyle(.segmented)

                if preferences.settings.schedule.mode == .sun {
                    LabeledContent("Night window", value: sunScheduleSummary)
                    coordinateField("Latitude", value: $preferences.settings.schedule.latitude)
                    coordinateField("Longitude", value: $preferences.settings.schedule.longitude)
                }

                Text("24-hour local time. A window can cross midnight. Equal start and end times make an empty window.")
                    .font(.callout)
                    .foregroundStyle(.secondary)
            }

            Section(ActivePhase.day.title) {
                profileControls(profile: $preferences.settings.day)
                phaseBoundaryTime(for: .day, time: $preferences.settings.schedule.nightEnd)
            }

            Section(ActivePhase.night.title) {
                profileControls(profile: $preferences.settings.night)
                phaseBoundaryTime(for: .night, time: $preferences.settings.schedule.nightStart)
            }

            Section(ActivePhase.sleep.title) {
                profileControls(profile: $preferences.settings.sleep)
                Toggle("Enable bedtime profile", isOn: $preferences.settings.schedule.sleepEnabled)
                timePicker("Bedtime starts", time: $preferences.settings.schedule.bedtime)
                    .disabled(!preferences.settings.schedule.sleepEnabled)
                timePicker("Wake time", time: $preferences.settings.schedule.wakeTime)
                    .disabled(!preferences.settings.schedule.sleepEnabled)
            }

            Section("Transitions") {
                if preferences.settings.schedule.usesSolarCurve() {
                    LabeledContent("Day/night", value: L10n.string("Solar curve"))
                } else {
                    durationField(
                        "Day/night",
                        value: $preferences.settings.schedule.dayNightTransitionSeconds,
                        range: 0...28_800
                    )
                }
                durationField(
                    ActivePhase.sleep.title,
                    value: $preferences.settings.schedule.sleepTransitionSeconds,
                    range: 0...14_400
                )
                .disabled(!preferences.settings.schedule.sleepEnabled)
                Text("Durations are centered on each switch: half before, half after. Nearby switches automatically shorten the windows to prevent overlapping transitions. The solar curve follows the sun instead of the Day/night duration.")
                    .font(.callout)
                    .foregroundStyle(.secondary)
            }
        }
        .formStyle(.grouped)
    }

    @ViewBuilder
    private func phaseBoundaryTime(for phase: ActivePhase, time: Binding<TimeOfDay>) -> some View {
        let title = phase == .day ? "Day starts" : "Evening starts"
        if preferences.settings.schedule.mode == .sun {
            let events = preferences.settings.schedule.sunEvents(on: Date())
            let boundary = phase == .day ? events?.sunrise : events?.sunset
            if let boundary {
                LabeledContent(L10n.string(title), value: clockText(boundary, calendar: .current))
            }
            Text("Sun times are automatic. The manual time below is used only when coordinates or sun events are unavailable.")
                .font(.callout)
                .foregroundStyle(.secondary)
            timePicker(phase == .day ? "Fallback day starts" : "Fallback evening starts", time: time)
        } else {
            timePicker(title, time: time)
        }
    }

    private var systemTab: some View {
        Form {
            Section("Behavior") {
                Toggle("Start at login", isOn: $preferences.settings.launchAtLogin)
                if preferences.loginItemNeedsApproval {
                    HStack {
                        Label(
                            "macOS is blocking Luma's login item. Approve it in System Settings.",
                            systemImage: "exclamationmark.triangle.fill"
                        )
                        .foregroundStyle(.orange)
                        Spacer()
                        Button("Open Login Items") {
                            preferences.openLoginItemSettings()
                        }
                    }
                }
                Toggle("Use overlay fallback", isOn: $preferences.settings.useOverlayFallback)
            }

            Section("Status") {
                LabeledContent("Active phase", value: displayController.runtime.activePhase.title)
                LabeledContent("Displays", value: "\(displayController.runtime.displayCount)")
                LabeledContent("Fallback", value: L10n.string(displayController.runtime.usedOverlayFallback ? "Overlay" : "Gamma"))
                if let error = displayController.runtime.lastError {
                    Text(error)
                        .foregroundStyle(.secondary)
                }
            }

            Section("Import") {
                Button("Import Iris Visual Settings") {
                    importStatus = preferences.importSafeIrisPreferences()
                        ? L10n.string("Imported visual and schedule settings.")
                        : L10n.string("No Iris preferences plist was found.")
                }
                if let importStatus {
                    Text(importStatus)
                        .foregroundStyle(.secondary)
                }
            }

            Section("Reset") {
                Button("Restore Luma Defaults") {
                    preferences.resetToDefaults()
                }
                Button("Reset Display Now") {
                    displayController.setPaused(true)
                    displayController.resetDisplay()
                }
            }
        }
        .formStyle(.grouped)
    }

    private var presetsSection: some View {
        Section("Presets") {
            Picker("Strength", selection: Binding(
                get: { preferences.settings.selectedPreset },
                set: { preferences.applyPreset($0) }
            )) {
                ForEach(LumaPreset.allCases) { preset in
                    Text(preset.title).tag(preset)
                }
            }
            .pickerStyle(.menu)

            Text(preferences.settings.selectedPreset.detail)
                .foregroundStyle(.secondary)
        }
    }

    @ViewBuilder
    private func profileControls(profile: Binding<DisplayProfile>) -> some View {
        SliderRow(title: "Temperature", value: profileComponentBinding(profile, \.kelvin, markingCustom: preferences), range: DisplayProfile.kelvinRange, step: 100, suffix: "K")
        SliderRow(title: "Brightness", value: profileComponentBinding(profile, \.brightness, markingCustom: preferences), range: DisplayProfile.brightnessRange, step: 1, suffix: "%")
            .help("Brightness adjusts the image signal, not hardware backlight. It is not applied in overlay fallback.")
        SliderRow(title: "Dim opacity", value: profileComponentBinding(profile, \.dimOpacity, markingCustom: preferences), range: DisplayProfile.dimOpacityRange, step: 1, suffix: "%")
            .help("Dim further reduces the gamma signal, or increases overlay opacity when fallback is in use.")
    }

    private func timePicker(_ title: String, time: Binding<TimeOfDay>) -> some View {
        HStack {
            Text(L10n.string(title))
            Spacer()
            Picker("Hour", selection: Binding(
                get: { time.wrappedValue.hour },
                set: { time.wrappedValue.hour = $0 }
            )) {
                ForEach(0..<24, id: \.self) { hour in
                    Text(String(format: "%02d", hour)).tag(hour)
                }
            }
            .pickerStyle(.menu)
            .labelsHidden()
            .accessibilityLabel(L10n.format("%@ hour (24-hour)", L10n.string(title)))
            .frame(width: 64)
            Text(":")
                .foregroundStyle(.secondary)
            Picker("Minute", selection: Binding(
                get: { time.wrappedValue.minute },
                set: { time.wrappedValue.minute = $0 }
            )) {
                ForEach(0..<60, id: \.self) { minute in
                    Text(String(format: "%02d", minute)).tag(minute)
                }
            }
            .pickerStyle(.menu)
            .labelsHidden()
            .accessibilityLabel(L10n.format("%@ minute", L10n.string(title)))
            .frame(width: 64)
        }
    }

    private var scheduleOverview: some View {
        TimelineView(.periodic(from: .now, by: 60)) { context in
            let schedule = preferences.settings.schedule
            let calendar = Calendar.current
            let intervals = schedule.phaseIntervals(on: context.date, calendar: calendar)
            VStack(alignment: .leading, spacing: 12) {
                HStack(alignment: .firstTextBaseline) {
                    Text("Today at a glance")
                        .font(.headline)
                    Spacer()
                    Text("Preview")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                Text("Automatically updates from your settings · 24-hour local time")
                    .font(.callout)
                    .foregroundStyle(.secondary)

                DayArcView(schedule: schedule, now: context.date, showsFullDayLabels: true)
                    .frame(height: 112)

                HStack(spacing: 20) {
                    ForEach([ActivePhase.day, .night, .sleep], id: \.self) { phase in
                        HStack(spacing: 6) {
                            Circle()
                                .fill(phase.timelineColor)
                                .frame(width: 9, height: 9)
                            Text(phase.title)
                        }
                    }
                }
                .font(.callout)

                HStack {
                    Text(L10n.format("Scheduled now: %@", schedule.phase(at: context.date, calendar: calendar).title))
                        .fontWeight(.medium)
                    Spacer()
                    if let next = schedule.nextPhaseChange(after: context.date, calendar: calendar) {
                        Text(L10n.format("Next: %@ at %@", next.phase.title, clockText(next.date, calendar: calendar)))
                            .foregroundStyle(.secondary)
                    }
                }
                .font(.callout)

                if schedule.mode == .sun, !schedule.usesSolarCurve(at: context.date, calendar: calendar) {
                    Label(
                        schedule.hasValidSunCoordinates
                            ? L10n.string("Using manual fallback: sun events are unavailable today.")
                            : L10n.string("Using manual fallback: enter valid latitude and longitude below."),
                        systemImage: "info.circle"
                    )
                    .font(.callout)
                    .foregroundStyle(.secondary)
                }

                DisclosureGroup("All time ranges", isExpanded: $showScheduleDetails) {
                    ForEach(intervals) { interval in
                        HStack {
                            Text(interval.phase.title)
                            Spacer()
                            Text(intervalText(interval, on: context.date, calendar: calendar))
                                .monospacedDigit()
                        }
                        .padding(.top, 6)
                    }
                    Text("Bedtime takes priority over Evening and Day. Day fills the remaining hours. Ranges include the start and exclude the end; display effects blend around these switch times.")
                        .font(.callout)
                        .foregroundStyle(.secondary)
                        .padding(.top, 6)
                }

                ForEach(schedule.configurationIssues(on: context.date, calendar: calendar)) { issue in
                    Label(issue.message, systemImage: "exclamationmark.triangle")
                        .font(.callout)
                        .foregroundStyle(.orange)
                }
            }
            .padding(.vertical, 4)
        }
    }

    private func clockText(_ date: Date, calendar: Calendar) -> String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.calendar = calendar
        formatter.timeZone = calendar.timeZone
        formatter.dateFormat = "HH:mm"
        return formatter.string(from: date)
    }

    private func intervalText(_ interval: PhaseInterval, on date: Date, calendar: Calendar) -> String {
        let end = calendar.isDate(interval.end, inSameDayAs: date)
            ? clockText(interval.end, calendar: calendar)
            : "24:00"
        return "\(clockText(interval.start, calendar: calendar)) – \(end)"
    }

    private func durationField(_ title: String, value: Binding<Double>, range: ClosedRange<Double>) -> some View {
        HStack {
            Text(L10n.string(title))
            Spacer()
            Stepper(value: value, in: range, step: 900) {
                Text(durationText(value.wrappedValue))
                    .monospacedDigit()
                    .frame(width: 110, alignment: .trailing)
            }
            .frame(width: 168)
        }
    }

    private func durationText(_ seconds: Double) -> String {
        let minutes = Int((max(seconds, 0) / 60).rounded())
        if minutes < 1 {
            return L10n.format("%ds", Int(max(seconds, 0)))
        }

        if minutes < 60 {
            return L10n.format("%dm", minutes)
        }

        let hours = minutes / 60
        let remainingMinutes = minutes % 60
        if remainingMinutes == 0 {
            return L10n.format("%dh", hours)
        }

        return L10n.format("%dh %dm", hours, remainingMinutes)
    }

    private func coordinateField(_ title: String, value: Binding<Double>) -> some View {
        HStack {
            Text(L10n.string(title))
            Spacer()
            TextField(L10n.string(title), value: value, format: .number.precision(.fractionLength(4)))
                .labelsHidden()
                .accessibilityLabel(L10n.string(title))
                .multilineTextAlignment(.trailing)
                .frame(width: 120)
        }
    }

    private var sunScheduleSummary: String {
        let schedule = preferences.settings.schedule
        guard schedule.hasValidSunCoordinates else {
            return L10n.string("Invalid coordinates; using manual fallback")
        }

        guard let events = schedule.sunEvents(on: Date()) else {
            return L10n.string("No sun event today; using manual fallback")
        }

        let formatter = DateFormatter()
        formatter.timeStyle = .short
        formatter.dateStyle = .none
        return L10n.format("%@ to %@", formatter.string(from: events.sunset), formatter.string(from: events.sunrise))
    }
}

private struct SliderRow: View {
    let title: String
    @Binding var value: Double
    let range: ClosedRange<Double>
    let step: Double
    let suffix: String

    var body: some View {
        HStack {
            Text(L10n.string(title))
                .frame(width: 110, alignment: .leading)
            Slider(value: $value, in: range, step: step)
            Text("\(Int(value))\(suffix)")
                .monospacedDigit()
                .frame(width: 72, alignment: .trailing)
        }
    }
}
