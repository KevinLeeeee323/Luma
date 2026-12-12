import SwiftUI

struct MenuBarView: View {
    @Environment(\.openWindow) private var openWindow
    @EnvironmentObject private var preferences: PreferencesStore
    @EnvironmentObject private var displayController: DisplayController
    @State private var selectedPhase: ActivePhase = .day
    @State private var now = Date()

    private let editablePhases: [ActivePhase] = [.day, .night, .sleep]
    private let presetOptions = LumaPreset.allCases

    var body: some View {
        VStack(spacing: 0) {
            header

            DayArcView(schedule: preferences.settings.schedule, now: now)
                .frame(height: 78)
                .padding(.horizontal, 14)
                .padding(.bottom, 12)

            pauseRow
                .padding(.horizontal, 14)
                .padding(.bottom, 12)

            Hairline()

            phaseEditor
                .padding(.horizontal, 14)
                .padding(.vertical, 10)

            footer
        }
        .frame(width: 316)
        .background(LumaPalette.popoverBackground)
        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .stroke(LumaPalette.border, lineWidth: 0.5)
        }
        .shadow(color: .black.opacity(0.45), radius: 24, y: 12)
        .environment(\.colorScheme, .dark)
        .tint(LumaPalette.accent)
        .onAppear {
            selectedPhase = normalized(displayController.runtime.activePhase)
        }
        .onReceive(Timer.publish(every: 60, on: .main, in: .common).autoconnect()) { date in
            now = date
        }
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 2) {
            HStack(alignment: .center, spacing: 10) {
                HStack(alignment: .center, spacing: 10) {
                    LumaMark(size: 20, color: headerPhaseColor)

                    Text(displayController.runtime.isPaused ? L10n.string("Paused") : displayController.runtime.activePhase.title)
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(LumaPalette.primaryText)
                }
                .frame(height: 28, alignment: .center)

                Spacer(minLength: 8)

                presetMenu
                    .frame(height: 28, alignment: .center)
                    .padding(.trailing, -4)
            }
            .frame(height: 28)

            Text(statusDetail)
                .font(.system(size: 11))
                .foregroundStyle(LumaPalette.secondaryText)
                .lineLimit(1)
                .minimumScaleFactor(0.88)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.leading, 30)
        }
        .padding(.horizontal, 14)
        .padding(.top, 12)
        .padding(.bottom, 10)
    }

    private var presetMenu: some View {
        Picker("Display preset", selection: Binding(
            get: { preferences.settings.selectedPreset },
            set: { preferences.applyPreset($0) }
        )) {
            ForEach(presetOptions) { preset in
                Text(preset.title).tag(preset)
            }
        }
        .pickerStyle(.menu)
        .labelsHidden()
        .controlSize(.regular)
        .tint(LumaPalette.primaryText)
        .frame(width: 112)
        .accessibilityLabel("Display preset")
        .accessibilityValue(preferences.settings.selectedPreset.title)
        .help("Choose a display preset")
    }

    private var statusDetail: String {
        if displayController.runtime.isPaused {
            return L10n.string("Display reset to normal")
        }

        let profile = displayController.runtime.lastAppliedProfile
        let fallback = displayController.runtime.usedOverlayFallback ? " · \(L10n.string("Overlay"))" : ""
        return "\(profile.kelvinText) · \(profile.brightnessText) · \(nextTransitionText)\(fallback)"
    }

    private var nextTransitionText: String {
        guard let transition = nextPhaseChange(after: now) else {
            return L10n.string(preferences.settings.schedule.mode == .sun ? "sun schedule" : "manual schedule")
        }

        return L10n.format("%@ at %@", transition.phase.title, transition.date.shortTimeString)
    }

    private var headerPhaseColor: Color {
        displayController.runtime.isPaused
            ? LumaPalette.secondaryText
            : displayController.runtime.activePhase.timelineColor
    }

    private var pauseRow: some View {
        HStack(spacing: 10) {
            Image(systemName: "pause.fill")
                .font(.system(size: 12, weight: .semibold))
                .foregroundStyle(LumaPalette.secondaryText)
                .frame(width: 14)

            Text("Pause")
                .font(.system(size: 12))
                .foregroundStyle(LumaPalette.primaryText)

            Spacer()

            Toggle("", isOn: pauseBinding)
                .labelsHidden()
                .toggleStyle(.switch)
                .controlSize(.small)
        }
        .padding(.horizontal, 10)
        .frame(height: 36)
        .background(LumaPalette.controlFill, in: RoundedRectangle(cornerRadius: 8, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: 8, style: .continuous)
                .stroke(LumaPalette.subtleBorder, lineWidth: 0.5)
        }
    }

    private var phaseEditor: some View {
        VStack(alignment: .leading, spacing: 12) {
            PhaseSegmentedControl(selection: $selectedPhase, phases: editablePhases)

            ProfileSliderRow(
                title: "Warmth",
                value: profileComponentBinding(profileBinding(for: selectedPhase), \.kelvin, markingCustom: preferences),
                range: DisplayProfile.kelvinRange,
                step: 100,
                format: { "\(Int($0))K" }
            )

            ProfileSliderRow(
                title: "Brightness",
                value: profileComponentBinding(profileBinding(for: selectedPhase), \.brightness, markingCustom: preferences),
                range: DisplayProfile.brightnessRange,
                step: 1,
                format: { "\(Int($0))%" }
            )
            .help("Brightness adjusts the image signal, not hardware backlight. It is not applied in overlay fallback.")

            ProfileSliderRow(
                title: "Dim",
                value: profileComponentBinding(profileBinding(for: selectedPhase), \.dimOpacity, markingCustom: preferences),
                range: DisplayProfile.dimOpacityRange,
                step: 1,
                format: { "\(Int($0))%" }
            )
            .help("Dim further reduces the gamma signal, or increases overlay opacity when fallback is in use.")
        }
    }

    private var footer: some View {
        HStack(spacing: 4) {
            FooterIconButton(systemName: "gearshape", help: "Settings") {
                openWindow(id: "settings")
                NSApp.activate(ignoringOtherApps: true)
            }

            FooterIconButton(systemName: "arrow.counterclockwise", help: "Reset display") {
                displayController.setPaused(true)
                displayController.resetDisplay()
            }

            Spacer()

            FooterIconButton(systemName: "power", help: "Quit") {
                displayController.resetDisplay()
                NSApp.terminate(nil)
            }
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 6)
        .background(LumaPalette.footerFill)
        .overlay(alignment: .top) {
            Hairline()
        }
    }

    private var pauseBinding: Binding<Bool> {
        Binding(
            get: { displayController.runtime.isPaused },
            set: { displayController.setPaused($0) }
        )
    }

    private func profileBinding(for phase: ActivePhase) -> Binding<DisplayProfile> {
        Binding(
            get: {
                switch phase {
                case .day:
                    preferences.settings.day
                case .night:
                    preferences.settings.night
                case .sleep:
                    preferences.settings.sleep
                case .paused:
                    preferences.settings.day
                }
            },
            set: { profile in
                switch phase {
                case .day:
                    preferences.settings.day = profile
                case .night:
                    preferences.settings.night = profile
                case .sleep:
                    preferences.settings.sleep = profile
                case .paused:
                    preferences.settings.day = profile
                }
            }
        )
    }

    private func nextPhaseChange(after date: Date) -> (date: Date, phase: ActivePhase)? {
        preferences.settings.schedule.nextPhaseChange(after: date)
    }

    private func normalized(_ phase: ActivePhase) -> ActivePhase {
        editablePhases.contains(phase) ? phase : .day
    }
}

/// Shared vector preview for the menu bar and Schedule settings.
struct DayArcView: View {
    @Environment(\.colorScheme) private var colorScheme
    let schedule: ScheduleSettings
    let now: Date
    var showsFullDayLabels = false

    private let calendar = Calendar.current
    private var isDark: Bool { colorScheme == .dark }
    private var intervals: [PhaseInterval] { schedule.phaseIntervals(on: now, calendar: calendar) }
    private var dayStart: Date { calendar.startOfDay(for: now) }
    private var dayEnd: Date { calendar.date(byAdding: .day, value: 1, to: dayStart) ?? dayStart.addingTimeInterval(86_400) }

    var body: some View {
        GeometryReader { proxy in
            ZStack(alignment: .bottomLeading) {
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .fill(isDark ? Color(red: 0.10, green: 0.085, blue: 0.07) : Color(red: 1, green: 0.97, blue: 0.91))

                LinearGradient(
                    stops: [
                        .init(color: .black.opacity(isDark ? 0.42 : 0.04), location: 0),
                        .init(color: .clear, location: 0.32),
                        .init(color: .clear, location: 0.72),
                        .init(color: .black.opacity(isDark ? 0.24 : 0.02), location: 1)
                    ],
                    startPoint: .top,
                    endPoint: .bottom
                )

                LinearGradient(
                    stops: [
                        .init(color: .black.opacity(isDark ? 0.52 : 0.04), location: 0),
                        .init(color: LumaPalette.dayBand.opacity(isDark ? 0.12 : 0.30), location: 0.30),
                        .init(color: LumaPalette.dayBand.opacity(isDark ? 0.14 : 0.32), location: 0.62),
                        .init(color: LumaPalette.nightBand.opacity(isDark ? 0.30 : 0.18), location: 0.86),
                        .init(color: .black.opacity(isDark ? 0.48 : 0.05), location: 1)
                    ],
                    startPoint: .leading,
                    endPoint: .trailing
                )

                ForEach(intervals) { interval in
                    interval.phase.timelineColor
                        .frame(width: proxy.size.width * (fraction(interval.end) - fraction(interval.start)), height: showsFullDayLabels ? 10 : 8)
                        .offset(x: proxy.size.width * fraction(interval.start))
                        .opacity(0.9)
                }

                tickLabels(in: proxy.size)
                transitionIcons(in: proxy.size)
                nowMarker(in: proxy.size)
            }
            .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .stroke(Color.primary.opacity(0.08), lineWidth: 0.5)
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Daily schedule preview")
        .accessibilityValue(intervals.map { L10n.format("%@: %@ to %@", $0.phase.title, $0.start.shortTimeString, $0.end.shortTimeString) }.joined(separator: ", "))
        .help("The colored band shows your scheduled phases. The dot marks the current time.")
    }

    private func fraction(_ date: Date) -> Double {
        min(max(date.timeIntervalSince(dayStart) / dayEnd.timeIntervalSince(dayStart), 0), 1)
    }

    private func date(atMinute minute: Int) -> Date {
        if minute == 1_440 { return dayEnd }
        return calendar.date(bySettingHour: minute / 60, minute: minute % 60, second: 0, of: dayStart) ?? dayStart
    }

    private func tickLabels(in size: CGSize) -> some View {
        ForEach(showsFullDayLabels ? TimelineTick.fullDay : TimelineTick.defaults) { tick in
            Text(tick.label)
                .font(.system(size: showsFullDayLabels ? 11 : 9.5, design: .monospaced))
                .foregroundStyle(Color.primary.opacity(0.5))
                .position(x: min(max(size.width * fraction(date(atMinute: tick.minute)), 24), size.width - 24), y: size.height * 0.18)
        }
    }

    private func transitionIcons(in size: CGSize) -> some View {
        let points = transitionFractions

        return ZStack {
            Image(systemName: "sun.max.fill")
                .font(.system(size: showsFullDayLabels ? 15 : 11, weight: .semibold))
                .foregroundStyle(isDark ? LumaPalette.dayBand : Color(red: 0.62, green: 0.36, blue: 0.06))
                .position(x: size.width * points.sunrise, y: size.height * 0.51)

            Image(systemName: "moon.fill")
                .font(.system(size: showsFullDayLabels ? 15 : 11, weight: .semibold))
                .foregroundStyle(LumaPalette.nightBand.opacity(0.92))
                .position(x: size.width * points.sunset, y: size.height * 0.51)
        }
    }

    private func nowMarker(in size: CGSize) -> some View {
        let x = size.width * currentFraction

        return ZStack {
            Rectangle()
                .fill(Color.primary.opacity(0.18))
                .frame(width: 1)
                .position(x: x, y: size.height / 2)

            Circle()
                .fill(isDark ? Color.white : Color(red: 0.30, green: 0.22, blue: 0.12))
                .frame(width: 12, height: 12)
                .shadow(color: LumaPalette.dayBand.opacity(0.75), radius: 8)
                .overlay {
                    Circle()
                        .stroke(Color.primary.opacity(0.12), lineWidth: 6)
                }
                .position(x: x, y: size.height * 0.72)
        }
    }

    private var transitionFractions: (sunrise: Double, sunset: Double) {
        if schedule.mode == .sun,
           let events = schedule.sunEvents(on: now, calendar: calendar) {
            return (
                fraction(events.sunrise),
                fraction(events.sunset)
            )
        }

        return (
            fraction(date(atMinute: schedule.nightEnd.minutesSinceMidnight)),
            fraction(date(atMinute: schedule.nightStart.minutesSinceMidnight))
        )
    }

    private var currentFraction: Double {
        fraction(now)
    }
}

private struct TimelineTick: Identifiable {
    let minute: Int
    let label: String

    var id: Int {
        minute
    }

    static let defaults = [
        TimelineTick(minute: 4 * 60, label: L10n.string("4a")),
        TimelineTick(minute: 6 * 60, label: L10n.string("6a")),
        TimelineTick(minute: 12 * 60, label: L10n.string("12p")),
        TimelineTick(minute: 18 * 60, label: L10n.string("6p")),
        TimelineTick(minute: 21 * 60, label: L10n.string("9p"))
    ]

    static let fullDay = [0, 6, 12, 18, 24].map {
        TimelineTick(minute: $0 * 60, label: String(format: "%02d:00", $0))
    }
}

private struct ProfileSliderRow: View {
    let title: String
    @Binding var value: Double
    let range: ClosedRange<Double>
    let step: Double
    let format: (Double) -> String

    var body: some View {
        HStack(spacing: 10) {
            Text(L10n.string(title))
                .font(.system(size: 12))
                .foregroundStyle(LumaPalette.primaryText)
                .frame(width: 72, alignment: .leading)

            Slider(value: $value, in: range, step: step)
                .controlSize(.small)
                .tint(LumaPalette.accent)

            Text(format(value))
                .font(.system(size: 11, design: .monospaced))
                .foregroundStyle(LumaPalette.secondaryText)
                .frame(width: 48, alignment: .trailing)
        }
        .frame(height: 22)
    }
}

private struct PhaseSegmentedControl: View {
    @Binding var selection: ActivePhase
    let phases: [ActivePhase]

    var body: some View {
        HStack(spacing: 2) {
            ForEach(phases, id: \.self) { phase in
                Button {
                    selection = phase
                } label: {
                    Text(phase.title)
                        .font(.system(size: 11.5, weight: selection == phase ? .semibold : .regular))
                        .foregroundStyle(selection == phase ? LumaPalette.primaryText : LumaPalette.secondaryText)
                        .frame(maxWidth: .infinity)
                        .frame(height: 24)
                        // Plain buttons otherwise leave transparent label space outside the hit region.
                        .contentShape(Rectangle())
                        .background(
                            selection == phase ? LumaPalette.segmentSelectedFill : .clear,
                            in: RoundedRectangle(cornerRadius: 5, style: .continuous)
                        )
                        .overlay {
                            if selection == phase {
                                RoundedRectangle(cornerRadius: 5, style: .continuous)
                                    .stroke(.white.opacity(0.10), lineWidth: 0.5)
                            }
                        }
                }
                .buttonStyle(.plain)
                .accessibilityAddTraits(selection == phase ? .isSelected : [])
            }
        }
        .padding(2)
        .background(LumaPalette.segmentFill, in: RoundedRectangle(cornerRadius: 7, style: .continuous))
    }
}

private struct FooterIconButton: View {
    let systemName: String
    let help: String
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Image(systemName: systemName)
                .font(.system(size: 13, weight: .medium))
                .foregroundStyle(LumaPalette.secondaryText)
                .frame(width: 28, height: 28)
                .contentShape(RoundedRectangle(cornerRadius: 6, style: .continuous))
        }
        .buttonStyle(.plain)
        .help(Text(L10n.string(help)))
    }
}

private struct Hairline: View {
    var body: some View {
        Rectangle()
            .fill(.white.opacity(0.07))
            .frame(height: 0.5)
    }
}

private struct LumaMark: View {
    let size: CGFloat
    let color: Color

    var body: some View {
        ZStack {
            Circle()
                .stroke(color.opacity(0.25), lineWidth: 1)
                .frame(width: size, height: size)
            Circle()
                .stroke(color.opacity(0.5), lineWidth: 1.1)
                .frame(width: size * 0.7, height: size * 0.7)
            Circle()
                .fill(color)
                .frame(width: size * 0.36, height: size * 0.36)
        }
        .frame(width: size, height: size)
    }
}

private enum LumaPalette {
    static let accent = Color(red: 0.94, green: 0.62, blue: 0.25)
    static let popoverBackground = Color(red: 0.12, green: 0.10, blue: 0.09).opacity(0.96)
    static let footerFill = Color.black.opacity(0.18)
    static let controlFill = Color.white.opacity(0.045)
    static let segmentFill = Color.black.opacity(0.25)
    static let segmentSelectedFill = Color.white.opacity(0.12)
    static let border = Color.white.opacity(0.08)
    static let subtleBorder = Color.white.opacity(0.055)
    static let primaryText = Color(red: 0.96, green: 0.94, blue: 0.91)
    static let secondaryText = primaryText.opacity(0.58)
    static let dayBand = Color(red: 0.96, green: 0.74, blue: 0.42)
    static let nightBand = Color(red: 0.86, green: 0.39, blue: 0.18)
    static let sleepBand = Color(red: 0.54, green: 0.20, blue: 0.13)
}

extension ActivePhase {
    var timelineColor: Color {
        switch self {
        case .day:
            LumaPalette.dayBand
        case .night:
            LumaPalette.nightBand
        case .sleep:
            LumaPalette.sleepBand
        case .paused:
            LumaPalette.secondaryText
        }
    }
}

private extension Date {
    var shortTimeString: String {
        let formatter = DateFormatter()
        formatter.dateStyle = .none
        formatter.timeStyle = .short
        return formatter.string(from: self)
    }
}

/// Bridges one numeric component of a profile to a `Double` slider binding,
/// switching the active preset to Custom whenever the user drags it. Shared by
/// the menu bar and Settings profile sliders.
@MainActor
func profileComponentBinding(
    _ profile: Binding<DisplayProfile>,
    _ keyPath: WritableKeyPath<DisplayProfile, Double>,
    markingCustom store: PreferencesStore
) -> Binding<Double> {
    Binding(
        get: { profile.wrappedValue[keyPath: keyPath] },
        set: {
            profile.wrappedValue[keyPath: keyPath] = $0
            store.markCustomPreset()
        }
    )
}
