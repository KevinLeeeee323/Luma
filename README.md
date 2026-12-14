# Luma

[English](README.md) | [简体中文](README.zh-CN.md)

Luma is a clean-room, native Apple Silicon macOS menu bar utility for screen warmth, dimming, and scheduled day/night display profiles.

This is KevinLeeeee323's independently maintained fork of [Connor Hountalas's Luma](https://github.com/chountalas/Luma). Fork downloads use `-fork.N` version tags and preserve the upstream MIT copyright and license.

<p align="center">
  <img src="docs/luma-panel-20261212.png" alt="Luma menu bar panel showing the day/night arc, preset menu, and warmth, brightness, and dim sliders" width="360">
</p>

Luma does not reuse Iris source code, assets, license behavior, or private app data. It is not affiliated with Iris, iristech.co, or any Iris product.

Presets let you switch the overall display effect between Clear, Light, Subtle, Balanced, Strong, Deep, Reading, Late Night, and Custom. Presets update Day, Evening, and Bedtime profiles together; manual slider changes switch the app to Custom.

Custom profiles are saved separately and restored when you return from a built-in preset, including after restarting Luma. Editing a preset with the sliders creates an updated Custom profile. Preset changes leave schedule times and transition durations unchanged.

## Features

- Warmth (color temperature) and dimming control from the menu bar
- Day, Evening, and Bedtime profiles that switch automatically
- Eight built-in presets plus a Custom mode driven by manual sliders
- Sunset/sunrise scheduling from your latitude/longitude, or a manual time window
- Optional one-time importer for existing Iris visual and schedule settings
- CoreGraphics gamma adjustment with a click-through overlay fallback for displays that reject direct gamma changes

## Language

Luma supports English and Simplified Chinese and follows the Mac's preferred app language. On supported macOS versions, you can choose a language specifically for Luma in System Settings → General → Language & Region → Applications, then restart Luma. Presets, custom profiles, and schedules are shared across languages.

## How Scheduling Works

Schedule times use the Mac's local time zone. Manual hours define an Evening window; it can cross midnight. With sunset/sunrise scheduling, the sun defines that window, and the manual hours are the fallback when coordinates or sun events are unavailable.

Bedtime takes priority during its enabled window, including any part that extends into Day hours. Evening applies within its window outside Bedtime, and Day fills all remaining hours. Each window includes its start and excludes its end; equal start and end times make an empty window. Settings → Display & Schedule shows today's effective, non-overlapping ranges in 24-hour time and warns about empty windows, Bedtime overriding Day, or Evening being fully covered by Bedtime.

The live **Today at a glance** preview below Presets in Display & Schedule uses the same vector timeline as the menu bar, with a phase legend and current-time marker. Each Day, Evening, and Bedtime section groups its three display sliders above the corresponding schedule times. The preview follows system light/dark appearance and updates as you edit schedule rules. Expand **All time ranges** for exact boundaries. In sun mode, the preview indicates when manual fallback is in use.

The ranges describe phase switches. Display effects blend around those times: a four-hour transition starts two hours before a switch and finishes two hours after it. Nearby switches automatically shorten transition windows to prevent overlap and sudden jumps. In sun mode, Day/Evening effects follow the solar elevation curve; Bedtime still uses its timed transitions.

## Brightness And Dim

Both controls adjust the image in software and leave the display's hardware backlight unchanged. In the normal gamma path, Brightness scales the color signal and Dim adds further attenuation. Within their supported ranges, the combined signal multiplier is `(brightness / 100) × (1 - dim / 100)`: at the same color temperature, 80% Brightness with 25% Dim produces the same gamma table as 60% Brightness with 0% Dim.

The current overlay fallback uses color temperature and Dim to determine the overlay color and opacity; it does not apply the Brightness value. The controls therefore behave differently in fallback mode. Hover over their sliders for a brief explanation.

## Requirements

- macOS 14.0 or later
- Apple Silicon Mac

## Download And Install

Download the DMG or ZIP from [this fork's Releases](https://github.com/KevinLeeeee323/Luma/releases). Quit Luma, copy `Luma.app` into `/Applications`, and open that copy. Replacing an existing installation preserves settings because the app identifier is unchanged. Run one copy of Luma at a time.

Fork builds are **ad-hoc signed and not notarized by Apple**. macOS may block the first launch; after checking the download's source, follow [Apple's instructions](https://support.apple.com/en-us/102445) to open it through Privacy & Security. `checksums.txt`, `LICENSE.txt`, and `NOTICE.md` accompany every release.

For the original author's version, use the [upstream Releases](https://github.com/chountalas/Luma/releases) or `brew install --cask chountalas/tap/luma`. Those downloads have their own signing and release policy; upstream Homebrew does not install this fork's changes.

## Privacy

Luma stores its own settings in the local macOS defaults store for the app. The optional Iris importer reads only the current user's local Iris preferences plist and maps visual and schedule values into Luma settings. It does not read Iris source code, license data, account data, or private app data.

## Build And Run

Install Xcode and XcodeGen, then run:

```bash
./script/build_and_run.sh --verify
```

The app uses a CoreGraphics gamma table where macOS allows it and falls back to click-through overlay windows if a display rejects direct gamma changes.

Quit other display-filter apps before using Luma as the daily driver. Running multiple display filters at the same time can make them override each other.

## Package A Downloadable App

```bash
RELEASE_LABEL=0.1.11-fork.1 BUILD_NUMBER=2 ./script/package_release.sh
```

This produces:

- `dist/Luma-0.1.11-fork.1-arm64.dmg`
- `dist/Luma-0.1.11-fork.1-arm64.zip`
- `dist/checksums.txt`
- `dist/LICENSE.txt` and `dist/NOTICE.md`, also included inside the app and DMG

The numeric app version comes from `project.yml`; `RELEASE_LABEL` distinguishes fork downloads. Local builds are signed ad hoc by default. To notarize a release, use your own `CODE_SIGN_IDENTITY` and `NOTARY_PROFILE` with `script/release.sh`.

## Automated Fork Releases

On `codex/fork-releases`, add release notes at `docs/releases/<tag>.md`, commit the changes, then push an annotated tag such as `v0.1.11-fork.2`. Its numeric version must match `project.yml`. The [release workflow](.github/workflows/build-release.yml) runs tests, builds arm64 DMG/ZIP packages, verifies them, uploads Actions artifacts, and publishes a GitHub Release in this repository. It uses GitHub's built-in token and ad-hoc signing.

For a build without publishing, run `gh workflow run build-release.yml --ref codex/fork-releases`. Download the resulting files from the Actions run. A tag build requires matching release notes and publishes only after all checks and asset uploads succeed.

## Contributing

Issues and pull requests are welcome for bug fixes, compatibility improvements, and small usability improvements. Please keep changes focused and include a local build or test result when possible.

For security issues, see `SECURITY.md`.

## License

Luma is released under the MIT License. See `LICENSE`.
