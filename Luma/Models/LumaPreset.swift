import Foundation

enum LumaPreset: String, Codable, CaseIterable, Identifiable {
    case clear
    case barely
    case subtle
    case balanced
    case high
    case deep
    case reading
    case lateNight
    case custom

    var id: String { rawValue }

    var title: String {
        switch self {
        case .clear: L10n.string("Clear")
        case .barely: L10n.string("Light")
        case .subtle: L10n.string("Subtle")
        case .balanced: L10n.string("Balanced")
        case .high: L10n.string("Strong")
        case .deep: L10n.string("Deep")
        case .reading: L10n.string("Reading")
        case .lateNight: L10n.string("Late Night")
        case .custom: L10n.string("Custom")
        }
    }

    var detail: String {
        switch self {
        case .clear: L10n.string("Near-neutral with no dimming")
        case .barely: L10n.string("Light evening warmth")
        case .subtle: L10n.string("Soft warmth and mild dimming")
        case .balanced: L10n.string("Daily default")
        case .high: L10n.string("Strong evening warmth")
        case .deep: L10n.string("Strong nighttime protection")
        case .reading: L10n.string("Warm, paper-like evening tone")
        case .lateNight: L10n.string("Very warm and dim for late work")
        case .custom: L10n.string("Manual profile settings")
        }
    }

    var profiles: PresetProfiles? {
        switch self {
        case .clear:
            PresetProfiles(
                day: DisplayProfile(kelvin: 6500, brightness: 100, dimOpacity: 0),
                night: DisplayProfile(kelvin: 6000, brightness: 100, dimOpacity: 0),
                sleep: DisplayProfile(kelvin: 5200, brightness: 98, dimOpacity: 1)
            )
        case .barely:
            PresetProfiles(
                day: DisplayProfile(kelvin: 6000, brightness: 100, dimOpacity: 0),
                night: DisplayProfile(kelvin: 5200, brightness: 99, dimOpacity: 1),
                sleep: DisplayProfile(kelvin: 4400, brightness: 96, dimOpacity: 3)
            )
        case .subtle:
            PresetProfiles(
                day: DisplayProfile(kelvin: 5600, brightness: 100, dimOpacity: 0),
                night: DisplayProfile(kelvin: 4500, brightness: 98, dimOpacity: 1),
                sleep: DisplayProfile(kelvin: 3500, brightness: 94, dimOpacity: 6)
            )
        case .balanced:
            PresetProfiles(
                day: .dayDefault,
                night: .nightDefault,
                sleep: .sleepDefault
            )
        case .high:
            PresetProfiles(
                day: DisplayProfile(kelvin: 4700, brightness: 100, dimOpacity: 1),
                night: DisplayProfile(kelvin: 3300, brightness: 94, dimOpacity: 7),
                sleep: DisplayProfile(kelvin: 2500, brightness: 84, dimOpacity: 16)
            )
        case .deep:
            PresetProfiles(
                day: DisplayProfile(kelvin: 4300, brightness: 98, dimOpacity: 3),
                night: DisplayProfile(kelvin: 2800, brightness: 88, dimOpacity: 13),
                sleep: DisplayProfile(kelvin: 2100, brightness: 74, dimOpacity: 26)
            )
        case .reading:
            PresetProfiles(
                day: DisplayProfile(kelvin: 5000, brightness: 100, dimOpacity: 0),
                night: DisplayProfile(kelvin: 3500, brightness: 94, dimOpacity: 5),
                sleep: DisplayProfile(kelvin: 2700, brightness: 84, dimOpacity: 14)
            )
        case .lateNight:
            PresetProfiles(
                day: DisplayProfile(kelvin: 4500, brightness: 98, dimOpacity: 4),
                night: DisplayProfile(kelvin: 2700, brightness: 84, dimOpacity: 18),
                sleep: DisplayProfile(kelvin: 1800, brightness: 65, dimOpacity: 36)
            )
        case .custom:
            nil
        }
    }
}

struct PresetProfiles: Codable, Equatable {
    var day: DisplayProfile
    var night: DisplayProfile
    var sleep: DisplayProfile
}
