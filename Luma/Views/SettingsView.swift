import SwiftUI

struct SettingsView: View {
    @EnvironmentObject private var preferences: PreferencesStore
    @EnvironmentObject private var displayController: DisplayController
    @State private var importStatus: String?

    var body: some View {
        TabView {
            profilesTab
                .tabItem {
                    Label("Profiles", systemImage: "slider.horizontal.3")
                }

            scheduleTab
                .tabItem {
                    Label("Schedule", systemImage: "clock")
                }

            systemTab
                .tabItem {
                    Label("System", systemImage: "gearshape")
                }
        }
        .padding()
    }

    private var profilesTab: some View {
        Form {
            presetsSection
            Section {
                Text("Day covers working hours. Evening begins at the night boundary, and Bedtime temporarily overrides it during your sleep window.")
                    .foregroundStyle(.secondary)
            }
            profileSection(ActivePhase.day.title, profile: $preferences.settings.day)
            profileSection(ActivePhase.night.title, profile: $preferences.settings.night)
            profileSection(ActivePhase.sleep.title, profile: $preferences.settings.sleep)
        }
        .formStyle(.grouped)
    }

    private var scheduleTab: some View {
        Form {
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
            }

            Section(preferences.settings.schedule.mode == .sun ? "Manual fallback" : ActivePhase.night.title) {
                timePicker("Starts", time: $preferences.settings.schedule.nightStart)
                timePicker("Ends", time: $preferences.settings.schedule.nightEnd)
            }

            Section(ActivePhase.sleep.title) {
                Toggle("Enable bedtime profile", isOn: $preferences.settings.schedule.sleepEnabled)
                timePicker("Bedtime", time: $preferences.settings.schedule.bedtime)
                timePicker("Wake", time: $preferences.settings.schedule.wakeTime)
            }

            Section("Transitions") {
                if preferences.settings.schedule.usesSolarCurve() {
                    LabeledContent("Day/night", value: "Solar curve")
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
            }
        }
        .formStyle(.grouped)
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
                LabeledContent("Fallback", value: displayController.runtime.usedOverlayFallback ? "Overlay" : "Gamma")
                if let error = displayController.runtime.lastError {
                    Text(error)
                        .foregroundStyle(.secondary)
                }
            }

            Section("Import") {
                Button("Import Iris Visual Settings") {
                    importStatus = preferences.importSafeIrisPreferences()
                        ? "Imported visual and schedule settings."
                        : "No Iris preferences plist was found."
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

    private func profileSection(_ title: String, profile: Binding<DisplayProfile>) -> some View {
        Section(title) {
            SliderRow(title: "Temperature", value: profileComponentBinding(profile, \.kelvin, markingCustom: preferences), range: DisplayProfile.kelvinRange, step: 100, suffix: "K")
            SliderRow(title: "Brightness", value: profileComponentBinding(profile, \.brightness, markingCustom: preferences), range: DisplayProfile.brightnessRange, step: 1, suffix: "%")
            SliderRow(title: "Dim opacity", value: profileComponentBinding(profile, \.dimOpacity, markingCustom: preferences), range: DisplayProfile.dimOpacityRange, step: 1, suffix: "%")
        }
    }

    private func timePicker(_ title: String, time: Binding<TimeOfDay>) -> some View {
        HStack {
            Text(title)
            Spacer()
            Picker("Hour", selection: Binding(
                get: { time.wrappedValue.hour },
                set: { time.wrappedValue.hour = $0 }
            )) {
                ForEach(0..<24, id: \.self) { hour in
                    Text(String(format: "%02d", hour)).tag(hour)
                }
            }
            .frame(width: 80)
            Picker("Minute", selection: Binding(
                get: { time.wrappedValue.minute },
                set: { time.wrappedValue.minute = $0 }
            )) {
                ForEach([0, 15, 30, 45], id: \.self) { minute in
                    Text(String(format: "%02d", minute)).tag(minute)
                }
            }
            .frame(width: 80)
        }
    }

    private func durationField(_ title: String, value: Binding<Double>, range: ClosedRange<Double>) -> some View {
        HStack {
            Text(title)
            Spacer()
            Stepper(value: value, in: range, step: 900) {
                Text(durationText(value.wrappedValue))
                    .monospacedDigit()
                    .frame(width: 72, alignment: .trailing)
            }
            .frame(width: 128)
        }
    }

    private func durationText(_ seconds: Double) -> String {
        let minutes = Int((max(seconds, 0) / 60).rounded())
        if minutes < 1 {
            return "\(Int(max(seconds, 0)))s"
        }

        if minutes < 60 {
            return "\(minutes)m"
        }

        let hours = minutes / 60
        let remainingMinutes = minutes % 60
        if remainingMinutes == 0 {
            return "\(hours)h"
        }

        return "\(hours)h \(remainingMinutes)m"
    }

    private func coordinateField(_ title: String, value: Binding<Double>) -> some View {
        HStack {
            Text(title)
            Spacer()
            TextField(title, value: value, format: .number.precision(.fractionLength(4)))
                .multilineTextAlignment(.trailing)
                .frame(width: 120)
        }
    }

    private var sunScheduleSummary: String {
        let schedule = preferences.settings.schedule
        guard schedule.hasValidSunCoordinates else {
            return "Invalid coordinates; using manual fallback"
        }

        guard let events = schedule.sunEvents(on: Date()) else {
            return "No sun event today; using manual fallback"
        }

        let formatter = DateFormatter()
        formatter.timeStyle = .short
        formatter.dateStyle = .none
        return "\(formatter.string(from: events.sunset)) to \(formatter.string(from: events.sunrise))"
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
            Text(title)
                .frame(width: 110, alignment: .leading)
            Slider(value: $value, in: range, step: step)
            Text("\(Int(value))\(suffix)")
                .monospacedDigit()
                .frame(width: 72, alignment: .trailing)
        }
    }
}
