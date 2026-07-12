# Luma Day/Night Refinement Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Make Luma's default phases more natural, its transitions more perceptually smooth, and its phase UI clearer without expanding the app's feature set.

**Architecture:** Keep the existing schedule-to-profile-to-display pipeline. Improve pure interpolation math in `DisplayProfile` and `TransitionCurve`, retune built-in `LumaPreset` values behind a versioned `PreferencesStore` migration, then apply limited label and hierarchy changes in the two SwiftUI surfaces.

**Tech Stack:** Swift 6, SwiftUI, AppKit/CoreGraphics, XCTest, Xcode command-line build tools.

---

## File Map

- `Luma/Models/DisplayProfile.swift`: perceptual Kelvin interpolation and refined default profile constants.
- `Luma/Models/LumaPreset.swift`: coherent Day / Evening / Bedtime values for every built-in preset.
- `Luma/Models/ScheduleSettings.swift`: shared smootherstep easing for solar and manual progress.
- `Luma/Support/TransitionCurve.swift`: smootherstep short-ramp easing.
- `Luma/Stores/PreferencesStore.swift`: one-time migration of selected built-in profiles to the new values.
- `Luma/Views/MenuBarView.swift`: clearer phase labels, next-phase status, and restrained selected-state/spacing polish.
- `Luma/Views/SettingsView.swift`: matching phase terminology and concise explanatory copy.
- `LumaTests/TransitionCurveTests.swift`: interpolation and easing regression coverage.
- `LumaTests/ScheduleSettingsTests.swift`: scheduled easing and title expectations.
- `LumaTests/LumaPresetTests.swift`: semantic ordering and Balanced targets.
- `LumaTests/PreferencesStoreTests.swift`: versioned migration and Custom preservation.

### Task 1: Perceptual interpolation and smoother easing

**Files:**
- Modify: `LumaTests/TransitionCurveTests.swift`
- Modify: `LumaTests/ScheduleSettingsTests.swift`
- Modify: `Luma/Models/DisplayProfile.swift`
- Modify: `Luma/Support/TransitionCurve.swift`
- Modify: `Luma/Models/ScheduleSettings.swift`

- [ ] **Step 1: Add failing interpolation and easing tests**

Add a midpoint test proving 6500K to 2500K interpolates through reciprocal color temperature, plus explicit quarter-point values for quintic smootherstep. Update the scheduled-profile test to expect eased progress and perceptual Kelvin interpolation while brightness and dimming remain linearly interpolated from the eased progress.

- [ ] **Step 2: Run the focused tests and verify the new expectations fail**

Run:

```bash
xcodebuild test -project Luma.xcodeproj -scheme Luma -destination 'platform=macOS' -only-testing:LumaTests/TransitionCurveTests -only-testing:LumaTests/ScheduleSettingsTests
```

Expected: the new perceptual midpoint and quintic quarter-point assertions fail against the current linear-Kelvin/cubic-smoothstep implementation.

- [ ] **Step 3: Implement minimal pure math changes**

In `DisplayProfile.interpolated`, clamp progress, convert Kelvin to mireds with `1_000_000 / kelvin`, interpolate the mired values, and convert back to Kelvin. Preserve exact start and target values at progress 0 and 1. Keep brightness and dim opacity linear.

Change both easing implementations to quintic smootherstep:

```swift
return t * t * t * (t * ((t * 6) - 15) + 10)
```

Use the same formula for solar progress and manual phase-transition progress so schedule-driven targets and the short display ramp share the same endpoint behavior.

- [ ] **Step 4: Re-run focused tests**

Run the Step 2 command. Expected: all selected tests pass.

### Task 2: Retune preset semantics behind a safe migration

**Files:**
- Modify: `LumaTests/LumaPresetTests.swift`
- Modify: `LumaTests/PreferencesStoreTests.swift`
- Modify: `Luma/Models/DisplayProfile.swift`
- Modify: `Luma/Models/LumaPreset.swift`
- Modify: `Luma/Stores/PreferencesStore.swift`

- [ ] **Step 1: Add failing semantic and migration tests**

Assert that each built-in preset has non-increasing Kelvin and brightness and non-decreasing dim opacity across Day to Evening to Bedtime. Assert Balanced is exactly 5200K/100%/0%, 3900K/97%/2%, and 3000K/90%/10%. Change the migration test key to `LumaSettings.presetProfilesRetuned.v5`, seed the previous v4 key, and verify built-in presets refresh while Custom profiles do not.

- [ ] **Step 2: Run focused tests and verify failure**

```bash
xcodebuild test -project Luma.xcodeproj -scheme Luma -destination 'platform=macOS' -only-testing:LumaTests/LumaPresetTests -only-testing:LumaTests/PreferencesStoreTests
```

Expected: Balanced target assertions and the v5 migration assertion fail.

- [ ] **Step 3: Implement the new preset ladder and migration key**

Set `DisplayProfile.dayDefault`, `.nightDefault`, and `.sleepDefault` to the Balanced values above. Retune all other built-in presets so Day remains usable and every phase progresses monotonically. Keep raw preset names and Codable cases unchanged. Bump only `presetProfileMigrationKey` from v4 to v5; reuse the existing guarded migration so only stored built-in selections are refreshed.

- [ ] **Step 4: Re-run focused tests**

Run the Step 2 command. Expected: all selected tests pass.

### Task 3: Clarify phase language and refine the existing panel

**Files:**
- Modify: `LumaTests/ScheduleSettingsTests.swift`
- Modify: `Luma/Models/ScheduleSettings.swift`
- Modify: `Luma/Views/MenuBarView.swift`
- Modify: `Luma/Views/SettingsView.swift`

- [ ] **Step 1: Add a test for stable user-facing phase titles**

Assert `.day.title == "Day"`, `.night.title == "Evening"`, `.sleep.title == "Bedtime"`, and `.paused.title == "Paused"` while raw values remain unchanged.

- [ ] **Step 2: Run the title test and verify failure**

```bash
xcodebuild test -project Luma.xcodeproj -scheme Luma -destination 'platform=macOS' -only-testing:LumaTests/ScheduleSettingsTests
```

Expected: Night and Sleep title assertions fail.

- [ ] **Step 3: Apply restrained UI changes**

Update `ActivePhase.title` only; do not rename enum cases. In `MenuBarView`, make the status line name the upcoming phase (for example, `Evening at 8:00 PM`), use the current phase's timeline color for the header mark, slightly increase selected-segment contrast, and remove redundant visual modifiers encountered in touched components. In `SettingsView`, use phase titles for section headers and add one secondary sentence explaining that Day is for working hours, Evening begins at the night boundary, and Bedtime overrides Evening during the sleep window.

- [ ] **Step 4: Re-run the title tests and build**

```bash
xcodebuild test -project Luma.xcodeproj -scheme Luma -destination 'platform=macOS' -only-testing:LumaTests/ScheduleSettingsTests
xcodebuild build -project Luma.xcodeproj -scheme Luma -destination 'platform=macOS' -configuration Debug
```

Expected: tests pass and build exits 0.

### Task 4: Cleanup and full verification

**Files:**
- Modify only files already touched above if cleanup is proven safe.

- [ ] **Step 1: Audit the touched surface for dead code**

Use `rg` to find orphaned helpers, stale phase strings, TODO markers, and references to the removed global-hotkey UI. Confirm every candidate has no remaining call sites before deleting it. Use `trash` for any user-created file deletion; no file deletion is expected.

- [ ] **Step 2: Run formatting and diff checks**

```bash
git diff --check
rg -n "TODO|FIXME|HACK|Night\"|Sleep\"|HotKey|hotkey" Luma LumaTests
```

Expected: no whitespace errors; remaining Night/Sleep strings are schedule concepts, persistence cases, test fixtures, or intentionally retained preset names.

- [ ] **Step 3: Run the complete verification suite**

```bash
xcodebuild test -project Luma.xcodeproj -scheme Luma -destination 'platform=macOS'
xcodebuild build -project Luma.xcodeproj -scheme Luma -destination 'platform=macOS' -configuration Debug
```

Expected: all tests pass and Debug build exits 0.

- [ ] **Step 4: Review final scope**

Inspect `git diff --stat`, `git diff`, and `git status --short`. Confirm no unrelated files changed, persistence raw values remain compatible, Custom settings are preserved, and no feature beyond the approved refinement was added.
