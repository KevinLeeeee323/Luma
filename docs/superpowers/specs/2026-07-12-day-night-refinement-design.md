# Luma Day/Night Refinement Design

## Goal

Make Luma's automatic display changes feel calmer and its day, evening, and bedtime profiles feel more intentional, while preserving the compact menu-bar workflow and existing feature set.

## Approaches Considered

### 1. Visual-only refresh

Keep all profile and transition behavior unchanged and adjust spacing, typography, and colors. This is low risk, but it would not address the core complaint that day/night settings and transitions do not feel natural.

### 2. Restrained semantic polish (selected)

Retune the built-in profiles, improve the interpolation math, clarify phase labels, and make a few small hierarchy refinements. This addresses the experience end to end without changing Luma's architecture or adding controls.

### 3. Full scheduling redesign

Replace the three profiles with a continuous timeline editor and richer automation controls. This could be powerful, but it would increase complexity and move well beyond a professional cleanup pass.

## Profile Semantics

The internal phase cases remain `day`, `night`, and `sleep` for persistence compatibility. User-facing labels become **Day**, **Evening**, and **Bedtime** so each profile communicates when it is intended to apply.

Built-in presets will follow three rules:

1. Day is the least altered profile, preserving clear whites and working brightness.
2. Evening is visibly warmer but only mildly dimmed.
3. Bedtime is the warmest and dimmest profile.

The Balanced default will use a gently warm daytime target rather than the current strongly amber 4300K setting. Clear will remain effectively neutral, while stronger presets will retain their character without making daytime settings implausibly aggressive. Existing custom profiles remain untouched.

## Transition Behavior

Luma will interpolate color temperature in reciprocal color temperature space (mireds), which better matches the perceived change between warm and cool light than direct Kelvin interpolation. Brightness and dim opacity remain linear.

Both short display ramps and scheduled manual transitions will use a quintic smootherstep curve. This preserves the existing durations while reducing visible acceleration changes at the beginning and end. Solar scheduling will retain its elevation-based behavior and use the same smoother curve.

No new transition controls are added. Existing stored durations and schedule modes remain compatible.

## Interface Refinement

The menu-bar panel keeps its current width, sections, and dark warm palette. Changes are limited to:

- clearer Day / Evening / Bedtime phase labels;
- a more concise status line that communicates the next phase by name;
- subtle improvements to selected-state contrast and section spacing;
- removal of any obsolete code or assets discovered within the touched UI and transition surfaces.

The Settings window uses the same phase language and adds short explanatory copy where it prevents ambiguity. It does not gain new tabs or advanced controls.

## Architecture and Data Flow

`DisplayProfile` remains the single profile value type and owns interpolation. `ScheduleSettings` continues to calculate phases and progress. `LumaSettings` maps schedule progress to profiles. `DisplayController` continues to apply target profiles using `TransitionCurve`.

This keeps scheduling, interpolation, and display side effects separate and independently testable. Persistence keys and Codable enum raw values remain unchanged.

## Error Handling and Compatibility

Gamma and overlay fallback behavior are unchanged. Stored custom settings, manual schedules, solar coordinates, and imported Iris settings continue to decode as before. Preset retuning is applied only through a versioned migration for users whose stored profiles still correspond to a selected built-in preset; Custom settings are never rewritten.

## Testing

Unit tests will cover:

- perceptual color-temperature interpolation and exact endpoints;
- the smootherstep curve's clamping, midpoint, and endpoint behavior;
- monotonic day-to-evening-to-bedtime preset progression;
- migration behavior that refreshes built-in presets without changing Custom profiles;
- existing schedule, persistence, and transition tests.

The final verification will run the complete test suite, a clean Debug build, and static checks for dead references in the touched surface.

## Scope Boundaries

This pass does not add location detection, new schedule modes, a timeline editor, global shortcuts, onboarding, or a new visual design system. It does not change gamma fallback mechanics or broaden platform support.
