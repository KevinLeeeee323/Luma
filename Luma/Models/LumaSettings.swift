import Foundation

struct ScheduledProfile: Equatable {
    var phase: ActivePhase
    var profile: DisplayProfile
}

struct LumaSettings: Codable, Equatable {
    var selectedPreset: LumaPreset = .balanced
    var day = DisplayProfile.dayDefault
    var night = DisplayProfile.nightDefault
    var sleep = DisplayProfile.sleepDefault
    // Kept separately so trying a built-in preset never destroys manual settings.
    var customProfiles = PresetProfiles(day: .dayDefault, night: .nightDefault, sleep: .sleepDefault)
    var schedule = ScheduleSettings()
    var launchAtLogin = true
    var useOverlayFallback = true

    init() {}

    init(
        selectedPreset: LumaPreset = .balanced,
        day: DisplayProfile = .dayDefault,
        night: DisplayProfile = .nightDefault,
        sleep: DisplayProfile = .sleepDefault,
        customProfiles: PresetProfiles? = nil,
        schedule: ScheduleSettings = ScheduleSettings(),
        launchAtLogin: Bool = true,
        useOverlayFallback: Bool = true
    ) {
        self.selectedPreset = selectedPreset
        self.day = day
        self.night = night
        self.sleep = sleep
        self.customProfiles = customProfiles ?? PresetProfiles(day: day, night: night, sleep: sleep)
        self.schedule = schedule
        self.launchAtLogin = launchAtLogin
        self.useOverlayFallback = useOverlayFallback
    }

    private enum CodingKeys: String, CodingKey {
        case selectedPreset
        case day
        case night
        case sleep
        case customProfiles
        case schedule
        case launchAtLogin
        case useOverlayFallback
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        selectedPreset = try container.decodeIfPresent(LumaPreset.self, forKey: .selectedPreset) ?? .balanced
        day = try container.decodeIfPresent(DisplayProfile.self, forKey: .day) ?? .dayDefault
        night = try container.decodeIfPresent(DisplayProfile.self, forKey: .night) ?? .nightDefault
        sleep = try container.decodeIfPresent(DisplayProfile.self, forKey: .sleep) ?? .sleepDefault
        // Older versions only stored active profiles. Preserve those on upgrade.
        customProfiles = try container.decodeIfPresent(PresetProfiles.self, forKey: .customProfiles)
            ?? PresetProfiles(day: day, night: night, sleep: sleep)
        schedule = try container.decodeIfPresent(ScheduleSettings.self, forKey: .schedule) ?? ScheduleSettings()
        launchAtLogin = try container.decodeIfPresent(Bool.self, forKey: .launchAtLogin) ?? true
        useOverlayFallback = try container.decodeIfPresent(Bool.self, forKey: .useOverlayFallback) ?? true
    }

    var activeProfiles: PresetProfiles {
        get { PresetProfiles(day: day, night: night, sleep: sleep) }
        set {
            day = newValue.day
            night = newValue.night
            sleep = newValue.sleep
        }
    }

    func profile(for phase: ActivePhase) -> DisplayProfile {
        switch phase {
        case .day: day
        case .night: night
        case .sleep: sleep
        case .paused: day
        }
    }

    func scheduledProfile(at date: Date = Date(), calendar: Calendar = .current) -> ScheduledProfile {
        let phase = schedule.phase(at: date, calendar: calendar)
        if let transition = schedule.phaseTransition(at: date, calendar: calendar),
           transition.from == .sleep || transition.to == .sleep {
            return ScheduledProfile(
                phase: phase,
                profile: DisplayProfile.interpolated(
                    from: profile(for: transition.from),
                    to: profile(for: transition.to),
                    progress: transition.progress
                )
            )
        }

        if phase == .sleep {
            return ScheduledProfile(phase: phase, profile: sleep)
        }

        if let solarNightProgress = schedule.solarNightProgress(at: date, calendar: calendar) {
            return ScheduledProfile(
                phase: phase,
                profile: DisplayProfile.interpolated(
                    from: day,
                    to: night,
                    progress: solarNightProgress
                )
            )
        }

        if let transition = schedule.phaseTransition(at: date, calendar: calendar) {
            return ScheduledProfile(
                phase: phase,
                profile: DisplayProfile.interpolated(
                    from: profile(for: transition.from),
                    to: profile(for: transition.to),
                    progress: transition.progress
                )
            )
        }

        return ScheduledProfile(phase: phase, profile: profile(for: phase))
    }
}
