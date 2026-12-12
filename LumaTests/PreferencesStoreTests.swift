import XCTest
import SwiftUI
@testable import Luma

@MainActor
final class PreferencesStoreTests: XCTestCase {
    private let settingsKey = "LumaSettings.v1"
    private let presetProfileMigrationKey = "LumaSettings.presetProfilesRetuned.v5"
    private let previousPresetProfileMigrationKey = "LumaSettings.presetProfilesRetuned.v4"
    private let launchAtLoginMigrationKey = "LumaSettings.launchAtLoginDefaulted.v2"

    func testV4BuiltInPresetRefreshPreservesOneHourTransitionPreferences() throws {
        let defaults = try makeDefaults()
        var oldBalanced = LumaSettings(
            selectedPreset: .balanced,
            day: DisplayProfile(kelvin: 2800, brightness: 100, dimOpacity: 0),
            night: DisplayProfile(kelvin: 1900, brightness: 85, dimOpacity: 10),
            sleep: DisplayProfile(kelvin: 3700, brightness: 80, dimOpacity: 20)
        )
        oldBalanced.schedule.dayNightTransitionSeconds = 3_600
        oldBalanced.schedule.sleepTransitionSeconds = 3_600
        defaults.set(try JSONEncoder().encode(oldBalanced), forKey: settingsKey)

        let store = PreferencesStore(defaults: defaults)
        let balanced = try XCTUnwrap(LumaPreset.balanced.profiles)

        XCTAssertEqual(store.settings.day, balanced.day)
        XCTAssertEqual(store.settings.night, balanced.night)
        XCTAssertEqual(store.settings.sleep, balanced.sleep)
        XCTAssertEqual(store.settings.schedule.dayNightTransitionSeconds, 3_600)
        XCTAssertEqual(store.settings.schedule.sleepTransitionSeconds, 3_600)
        XCTAssertTrue(defaults.bool(forKey: presetProfileMigrationKey))
    }

    func testPreV4BuiltInPresetMigratesLegacyTransitionDefaults() throws {
        let defaults = try makeDefaults()
        defaults.set(false, forKey: previousPresetProfileMigrationKey)
        var oldBalanced = LumaSettings(selectedPreset: .balanced)
        oldBalanced.schedule.dayNightTransitionSeconds = 3_600
        oldBalanced.schedule.sleepTransitionSeconds = 3_600
        defaults.set(try JSONEncoder().encode(oldBalanced), forKey: settingsKey)

        let store = PreferencesStore(defaults: defaults)

        XCTAssertEqual(store.settings.schedule.dayNightTransitionSeconds, ScheduleSettings.defaultDayNightTransitionSeconds)
        XCTAssertEqual(store.settings.schedule.sleepTransitionSeconds, ScheduleSettings.defaultSleepTransitionSeconds)
        XCTAssertTrue(defaults.bool(forKey: presetProfileMigrationKey))
    }

    func testCustomPresetProfilesAreNotMigrated() throws {
        let defaults = try makeDefaults()
        var custom = LumaSettings(
            selectedPreset: .custom,
            day: DisplayProfile(kelvin: 4300, brightness: 91, dimOpacity: 3),
            night: DisplayProfile(kelvin: 2900, brightness: 77, dimOpacity: 13),
            sleep: DisplayProfile(kelvin: 1800, brightness: 61, dimOpacity: 31)
        )
        custom.schedule.dayNightTransitionSeconds = 3_600
        custom.schedule.sleepTransitionSeconds = 3_600
        defaults.set(try JSONEncoder().encode(custom), forKey: settingsKey)

        let store = PreferencesStore(defaults: defaults)

        XCTAssertEqual(store.settings.day, custom.day)
        XCTAssertEqual(store.settings.night, custom.night)
        XCTAssertEqual(store.settings.sleep, custom.sleep)
        XCTAssertEqual(store.settings.schedule.dayNightTransitionSeconds, 3_600)
        XCTAssertEqual(store.settings.schedule.sleepTransitionSeconds, 3_600)
        XCTAssertTrue(defaults.bool(forKey: presetProfileMigrationKey))
    }

    func testLegacySettingsWithoutPresetKeyPreserveProfiles() throws {
        let defaults = try makeDefaults()
        let data = """
        {
          "day": { "kelvin": 3100, "brightness": 100, "dimOpacity": 1 },
          "night": { "kelvin": 2100, "brightness": 88, "dimOpacity": 12 },
          "sleep": { "kelvin": 1700, "brightness": 70, "dimOpacity": 25 },
          "launchAtLogin": false,
          "useOverlayFallback": true
        }
        """.data(using: .utf8)!
        defaults.set(data, forKey: settingsKey)

        let store = PreferencesStore(defaults: defaults)

        XCTAssertEqual(store.settings.selectedPreset, .balanced)
        XCTAssertEqual(store.settings.day, DisplayProfile(kelvin: 3100, brightness: 100, dimOpacity: 1))
        XCTAssertEqual(store.settings.night, DisplayProfile(kelvin: 2100, brightness: 88, dimOpacity: 12))
        XCTAssertEqual(store.settings.sleep, DisplayProfile(kelvin: 1700, brightness: 70, dimOpacity: 25))
        XCTAssertTrue(defaults.bool(forKey: presetProfileMigrationKey))
    }

    func testCustomProfilesSurviveEveryBuiltInPresetAndPreserveSchedule() throws {
        let defaults = try makeDefaults()
        let store = PreferencesStore(defaults: defaults)
        store.settings = LumaSettings(
            selectedPreset: .custom,
            day: DisplayProfile(kelvin: 6100, brightness: 93, dimOpacity: 4),
            night: DisplayProfile(kelvin: 4100, brightness: 82, dimOpacity: 11),
            sleep: DisplayProfile(kelvin: 2300, brightness: 71, dimOpacity: 24),
            launchAtLogin: false,
            useOverlayFallback: false
        )
        store.settings.schedule.nightStart = TimeOfDay(hour: 19, minute: 37)
        store.settings.schedule.bedtime = TimeOfDay(hour: 23, minute: 17)
        store.settings.schedule.dayNightTransitionSeconds = 900
        let custom = store.settings.activeProfiles
        let schedule = store.settings.schedule

        for preset in LumaPreset.allCases where preset != .custom {
            store.applyPreset(preset)
            XCTAssertEqual(store.settings.activeProfiles, preset.profiles)
            XCTAssertEqual(store.settings.customProfiles, custom)
            XCTAssertEqual(store.settings.schedule, schedule)
            XCTAssertFalse(store.settings.launchAtLogin)
            XCTAssertFalse(store.settings.useOverlayFallback)
        }
        store.applyPreset(.custom)
        XCTAssertEqual(store.settings.activeProfiles, custom)
        XCTAssertEqual(store.settings.selectedPreset, .custom)
        XCTAssertEqual(store.settings.schedule, schedule)
    }

    func testCustomProfilesSurviveRestartWhileBuiltInPresetIsSelected() throws {
        let defaults = try makeDefaults()
        let store = PreferencesStore(defaults: defaults)
        store.settings.night.dimOpacity = 19
        store.markCustomPreset()
        let custom = store.settings.activeProfiles
        store.applyPreset(.clear)

        let reopened = PreferencesStore(defaults: defaults)
        XCTAssertEqual(reopened.settings.selectedPreset, .clear)
        XCTAssertEqual(reopened.settings.activeProfiles, LumaPreset.clear.profiles)
        reopened.applyPreset(.custom)
        XCTAssertEqual(reopened.settings.activeProfiles, custom)
    }

    func testSliderBindingEditsCreateAndUpdatePersistentCustomProfiles() throws {
        let defaults = try makeDefaults()
        let store = PreferencesStore(defaults: defaults)
        store.applyPreset(.clear)
        let binding = Binding(
            get: { store.settings.night },
            set: { store.settings.night = $0 }
        )
        let warmth = profileComponentBinding(binding, \.kelvin, markingCustom: store)
        let brightness = profileComponentBinding(binding, \.brightness, markingCustom: store)
        let dim = profileComponentBinding(binding, \.dimOpacity, markingCustom: store)
        warmth.wrappedValue = 4200
        brightness.wrappedValue = 88
        dim.wrappedValue = 9

        XCTAssertEqual(store.settings.selectedPreset, .custom)
        XCTAssertEqual(store.settings.customProfiles.night, DisplayProfile(kelvin: 4200, brightness: 88, dimOpacity: 9))
        XCTAssertEqual(store.settings.day, LumaPreset.clear.profiles?.day)
        XCTAssertEqual(store.settings.sleep, LumaPreset.clear.profiles?.sleep)

        let reopened = PreferencesStore(defaults: defaults)
        reopened.applyPreset(.deep)
        reopened.applyPreset(.custom)
        XCTAssertEqual(reopened.settings.activeProfiles, store.settings.activeProfiles)
    }

    func testLegacyCustomJSONSeedsBackupFromExistingProfiles() throws {
        let defaults = try makeDefaults()
        let legacy = #"{"selectedPreset":"custom","day":{"kelvin":6100,"brightness":94,"dimOpacity":3},"night":{"kelvin":3700,"brightness":83,"dimOpacity":12},"sleep":{"kelvin":2200,"brightness":72,"dimOpacity":23}}"#.data(using: .utf8)!
        defaults.set(legacy, forKey: settingsKey)
        let store = PreferencesStore(defaults: defaults)
        let custom = store.settings.activeProfiles

        XCTAssertEqual(store.settings.customProfiles, custom)
        store.applyPreset(.clear)
        store.applyPreset(.custom)
        XCTAssertEqual(store.settings.activeProfiles, custom)
    }

    func testResetClearsSavedCustomProfiles() throws {
        let store = PreferencesStore(defaults: try makeDefaults())
        store.settings.sleep.kelvin = 1700
        store.markCustomPreset()
        store.applyPreset(.clear)
        store.resetToDefaults()
        store.applyPreset(.custom)

        XCTAssertEqual(store.settings.activeProfiles, LumaSettings().activeProfiles)
    }

    func testBuiltInProfileMigrationPreservesSeparateCustomBackup() throws {
        let defaults = try makeDefaults()
        var settings = LumaSettings()
        settings.customProfiles.night = DisplayProfile(kelvin: 2800, brightness: 78, dimOpacity: 21)
        defaults.set(try JSONEncoder().encode(settings), forKey: settingsKey)

        let store = PreferencesStore(defaults: defaults)
        XCTAssertEqual(store.settings.activeProfiles, LumaPreset.balanced.profiles)
        store.applyPreset(.custom)
        XCTAssertEqual(store.settings.activeProfiles, settings.customProfiles)
    }

    private func makeDefaults() throws -> UserDefaults {
        let suiteName = "LumaTests.\(UUID().uuidString)"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suiteName))
        defaults.removePersistentDomain(forName: suiteName)
        defaults.set(true, forKey: launchAtLoginMigrationKey)
        defaults.set(true, forKey: previousPresetProfileMigrationKey)
        return defaults
    }
}
