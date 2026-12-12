import Foundation

enum ActivePhase: String, Codable, CaseIterable {
    case day
    case night
    case sleep
    case paused

    var title: String {
        switch self {
        case .day: L10n.string("Day")
        case .night: L10n.string("Evening")
        case .sleep: L10n.string("Bedtime")
        case .paused: L10n.string("Paused")
        }
    }
}

enum ScheduleMode: String, Codable, CaseIterable, Identifiable {
    case sun
    case manual

    var id: String { rawValue }

    var title: String {
        switch self {
        case .sun: L10n.string("Sunset to sunrise")
        case .manual: L10n.string("Manual hours")
        }
    }
}

struct TimeOfDay: Codable, Equatable, Comparable {
    var hour: Int
    var minute: Int

    init(hour: Int, minute: Int) {
        self.hour = min(max(hour, 0), 23)
        self.minute = min(max(minute, 0), 59)
    }

    var minutesSinceMidnight: Int {
        hour * 60 + minute
    }

    static func < (lhs: TimeOfDay, rhs: TimeOfDay) -> Bool {
        lhs.minutesSinceMidnight < rhs.minutesSinceMidnight
    }
}

struct PhaseTransition: Equatable {
    var from: ActivePhase
    var to: ActivePhase
    var progress: Double
}

struct PhaseInterval: Equatable, Identifiable {
    var start: Date
    var end: Date
    var phase: ActivePhase

    var id: Date { start }
}

enum ScheduleIssue: String, Identifiable {
    case emptyEveningWindow
    case emptyBedtimeWindow
    case bedtimeOverridesDay
    case eveningFullyOverridden

    var id: String { rawValue }

    var message: String {
        switch self {
        case .emptyEveningWindow:
            L10n.string("Evening start and end are equal, so the manual Evening window is empty.")
        case .emptyBedtimeWindow:
            L10n.string("Bedtime and Wake are equal, so the Bedtime window is empty.")
        case .bedtimeOverridesDay:
            L10n.string("Bedtime extends into Day hours and takes priority there too.")
        case .eveningFullyOverridden:
            L10n.string("Bedtime covers the entire Evening window today, so Evening is never active.")
        }
    }
}

struct ScheduleSettings: Codable, Equatable {
    static let defaultDayNightTransitionSeconds: Double = 14_400
    static let defaultSleepTransitionSeconds: Double = 7_200
    static let fullNightSolarElevationDegrees: Double = -8
    static let fullDaySolarElevationDegrees: Double = 35

    var mode: ScheduleMode = .manual
    var nightStart = TimeOfDay(hour: 20, minute: 0)
    var nightEnd = TimeOfDay(hour: 6, minute: 0)
    // 200 is an out-of-range sentinel (valid latitude is -90...90) that keeps the
    // sun schedule on its manual fallback until the user enters real coordinates.
    var latitude: Double = 200
    var longitude: Double = 0
    var sleepEnabled = true
    var bedtime = TimeOfDay(hour: 0, minute: 0)
    var wakeTime = TimeOfDay(hour: 4, minute: 0)
    var dayNightTransitionSeconds: Double = Self.defaultDayNightTransitionSeconds
    var sleepTransitionSeconds: Double = Self.defaultSleepTransitionSeconds

    var hasValidSunCoordinates: Bool {
        latitude.isFinite
            && longitude.isFinite
            && (-90...90).contains(latitude)
            && (-180...180).contains(longitude)
    }

    func phase(at date: Date, calendar: Calendar = .current) -> ActivePhase {
        let components = calendar.dateComponents([.hour, .minute], from: date)
        let current = TimeOfDay(hour: components.hour ?? 0, minute: components.minute ?? 0)

        if sleepEnabled && contains(current, start: bedtime, end: wakeTime) {
            return .sleep
        }

        if mode == .sun,
           let events = sunEvents(on: date, calendar: calendar) {
            return date >= events.sunset || date < events.sunrise ? .night : .day
        }

        if contains(current, start: nightStart, end: nightEnd) {
            return .night
        }

        return .day
    }

    /// The same half-open intervals used by `phase(at:)`, clipped to one local day.
    /// Keeping dates (rather than assuming 1,440 minutes) also handles DST days.
    func phaseIntervals(on date: Date, calendar: Calendar = .current) -> [PhaseInterval] {
        let start = calendar.startOfDay(for: date)
        guard let end = calendar.date(byAdding: .day, value: 1, to: start) else {
            return []
        }

        let changes = phaseChangeBoundaries(around: date, calendar: calendar)
            .map(\.date)
            .filter { $0 > start && $0 < end }
        let boundaries = [start] + changes + [end]
        return zip(boundaries, boundaries.dropFirst()).map { start, end in
            let midpoint = start.addingTimeInterval(end.timeIntervalSince(start) / 2)
            return PhaseInterval(start: start, end: end, phase: phase(at: midpoint, calendar: calendar))
        }
    }

    func nextPhaseChange(after date: Date, calendar: Calendar = .current) -> (date: Date, phase: ActivePhase)? {
        phaseChangeBoundaries(around: date, calendar: calendar)
            .first(where: { $0.date > date })
            .map { ($0.date, $0.to) }
    }

    func configurationIssues(on date: Date, calendar: Calendar = .current) -> [ScheduleIssue] {
        var issues: [ScheduleIssue] = []
        if !usesSolarCurve(at: date, calendar: calendar), nightStart == nightEnd {
            issues.append(.emptyEveningWindow)
        }
        guard sleepEnabled else {
            return issues
        }
        if bedtime == wakeTime {
            issues.append(.emptyBedtimeWindow)
            return issues
        }

        var withoutBedtime = self
        withoutBedtime.sleepEnabled = false
        let baseIntervals = withoutBedtime.phaseIntervals(on: date, calendar: calendar)
        let effectiveIntervals = phaseIntervals(on: date, calendar: calendar)
        let sleepIntervals = effectiveIntervals.filter { $0.phase == .sleep }
        if baseIntervals.contains(where: { base in
            base.phase == .day && sleepIntervals.contains { sleep in
                max(base.start, sleep.start) < min(base.end, sleep.end)
            }
        }) {
            issues.append(.bedtimeOverridesDay)
        }
        if baseIntervals.contains(where: { $0.phase == .night }),
           !effectiveIntervals.contains(where: { $0.phase == .night }) {
            issues.append(.eveningFullyOverridden)
        }
        return issues
    }

    func sunEvents(on date: Date, calendar: Calendar = .current) -> SunCalculator.SunEvents? {
        guard hasValidSunCoordinates else {
            return nil
        }

        return SunCalculator.events(on: date, latitude: latitude, longitude: longitude, calendar: calendar)
    }

    func usesSolarCurve(at date: Date = Date(), calendar: Calendar = .current) -> Bool {
        mode == .sun && sunEvents(on: date, calendar: calendar) != nil
    }

    func solarNightProgress(at date: Date, calendar: Calendar = .current) -> Double? {
        guard usesSolarCurve(at: date, calendar: calendar),
              let elevation = SunCalculator.solarElevation(
                on: date,
                latitude: latitude,
                longitude: longitude,
                calendar: calendar
              ) else {
            return nil
        }

        let daylightProgress = smootherstep(
            edge0: Self.fullNightSolarElevationDegrees,
            edge1: Self.fullDaySolarElevationDegrees,
            value: elevation
        )
        return 1 - daylightProgress
    }

    func phaseTransition(at date: Date, calendar: Calendar = .current) -> PhaseTransition? {
        let boundaries = phaseChangeBoundaries(around: date, calendar: calendar)
        var nearest: (boundary: PhaseBoundary, distance: TimeInterval, progress: Double)?

        for (index, boundary) in boundaries.enumerated() {
            var duration = transitionSeconds(from: boundary.from, to: boundary.to)
            // Each centered window can use at most half the gap on either side.
            // Otherwise choosing the nearest boundary jumps between different blends.
            if index > boundaries.startIndex {
                duration = min(duration, boundary.date.timeIntervalSince(boundaries[index - 1].date))
            }
            if index + 1 < boundaries.endIndex {
                duration = min(duration, boundaries[index + 1].date.timeIntervalSince(boundary.date))
            }
            guard duration > 0 else {
                continue
            }

            let offset = date.timeIntervalSince(boundary.date)
            let halfDuration = duration / 2
            guard abs(offset) <= halfDuration else {
                continue
            }

            let progress = smootherstep(
                edge0: 0,
                edge1: 1,
                value: (offset + halfDuration) / duration
            )
            let distance = abs(offset)
            if nearest == nil || distance < nearest!.distance {
                nearest = (boundary, distance, progress)
            }
        }

        guard let nearest else {
            return nil
        }

        return PhaseTransition(
            from: nearest.boundary.from,
            to: nearest.boundary.to,
            progress: min(max(nearest.progress, 0), 1)
        )
    }

    private func phaseChangeBoundaries(around date: Date, calendar: Calendar) -> [PhaseBoundary] {
        uniqueDates(phaseChangeCandidates(around: date, calendar: calendar)).compactMap { candidate in
            let from = phase(at: candidate.addingTimeInterval(-1), calendar: calendar)
            let to = phase(at: candidate.addingTimeInterval(1), calendar: calendar)
            guard from != to else {
                return nil
            }

            return PhaseBoundary(date: candidate, from: from, to: to)
        }
    }

    private func phaseChangeCandidates(around date: Date, calendar: Calendar) -> [Date] {
        let startOfDay = calendar.startOfDay(for: date)
        var candidates: [Date] = []

        for dayOffset in -2...2 {
            guard let day = calendar.date(byAdding: .day, value: dayOffset, to: startOfDay) else {
                continue
            }

            if sleepEnabled {
                candidates.append(contentsOf: [
                    dateOn(day, time: bedtime, calendar: calendar),
                    dateOn(day, time: wakeTime, calendar: calendar)
                ].compactMap { $0 })
            }

            if mode == .sun, let events = sunEvents(on: day, calendar: calendar) {
                candidates.append(events.sunrise)
                candidates.append(events.sunset)
            } else {
                candidates.append(contentsOf: [
                    dateOn(day, time: nightStart, calendar: calendar),
                    dateOn(day, time: nightEnd, calendar: calendar)
                ].compactMap { $0 })
            }
        }

        return candidates
    }

    private func uniqueDates(_ dates: [Date]) -> [Date] {
        dates.sorted().reduce(into: [Date]()) { unique, date in
            if let last = unique.last, abs(date.timeIntervalSince(last)) < 0.5 {
                return
            }

            unique.append(date)
        }
    }

    private func dateOn(_ day: Date, time: TimeOfDay, calendar: Calendar) -> Date? {
        var components = calendar.dateComponents([.year, .month, .day], from: day)
        components.hour = time.hour
        components.minute = time.minute
        components.second = 0
        components.nanosecond = 0
        return calendar.date(from: components)
    }

    private func transitionSeconds(from: ActivePhase, to: ActivePhase) -> Double {
        let seconds = from == .sleep || to == .sleep
            ? sleepTransitionSeconds
            : dayNightTransitionSeconds
        return max(seconds, 0)
    }

    private func smootherstep(edge0: Double, edge1: Double, value: Double) -> Double {
        guard edge0 != edge1 else {
            return value < edge0 ? 0 : 1
        }

        let progress = min(max((value - edge0) / (edge1 - edge0), 0), 1)
        return progress * progress * progress * (progress * ((progress * 6) - 15) + 10)
    }

    private func contains(_ time: TimeOfDay, start: TimeOfDay, end: TimeOfDay) -> Bool {
        if start == end {
            return false
        }

        if start < end {
            return time >= start && time < end
        }

        return time >= start || time < end
    }
}

private struct PhaseBoundary {
    var date: Date
    var from: ActivePhase
    var to: ActivePhase
}
