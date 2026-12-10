# Smart Parking — Design QA

## Scope

- Design sources: `design_references/01_home.png` through `design_references/06_profile_settings.png`.
- Implementation: Flutter screens and shared widgets under `lib/`.
- Reference size: 942 × 1674 physical pixels, normalized as a 471 × 837 logical mobile viewport at 2×.
- Capture size: 471 × 837 logical pixels at DPR 1.
- Golden captures: `test/goldens/`.
- Side-by-side evidence: `artifacts/design_qa/`; reference is on the left and implementation is on the right.
- States captured: home, available parking, parking details, confirmed booking, active navigation, and profile/settings.

## Comparison passes

### Full-view comparison

All six source and implementation pairs were inspected in a single side-by-side image per screen. The final implementation preserves the source hierarchy, white/light-blue surfaces, navy and blue typography, green status accents, rounded cards, soft shadows, illustrated parking hero, map treatment, four-item bottom navigation, and primary action placement.

### Focused regions

- Header and hero: logo, notification indicator, avatar, screen title, underline, and parking illustration are present and optically aligned.
- Maps: map image, current-location marker, parking pins, selected parking pin, and simulated route are visible without clipping.
- Results and details: filter controls, parking imagery, recommendation state, pricing, availability, address, metrics, amenities, and reserve action remain readable and internally coherent.
- Booking and navigation: the confirmed reservation uses the selected parking, date, time, duration, spot, and computed price; navigation shows the same parking and spot with both actions visible.
- Profile: all preference and application-setting rows fit in the target viewport and retain functional controls.

## Fidelity surfaces

- Fonts: local Roboto assets are loaded for deterministic rendering; display, section, body, and metadata weights follow the reference hierarchy. No missing glyphs remain.
- Spacing and layout: major blocks, card radii, margins, gaps, and bottom navigation placement match the normalized reference. Primary actions remain above the bottom navigation.
- Colors: primary blue, navy text, green success/preference states, pale blue/green fills, borders, and shadows map consistently to shared theme tokens.
- Image quality: generated raster assets match the source subjects and crops for the city/vehicle hero, confirmation illustration, map, parking photos, and profile avatar. Images are sharp and free of placeholder artifacts.
- Behavior and accessibility: controls use semantic Flutter widgets, practical tap targets, readable contrast, scrollable content, persistent preferences, and stable layout at the target viewport.

## Primary interaction verification

- Destination validation and search to available parking.
- Closest, cheapest, EV, and accessible filters.
- Parking selection to coherent details.
- Arrival-time selection, 1–12 hour duration control, and dynamic price.
- Explicit confirmation before reservation creation.
- Local reservation persistence and availability decrement.
- Simulated navigation, external Maps launch action, and arrival action.
- Four bottom-navigation destinations.
- Vehicle, EV, accessibility, notification, theme, battery, and language preferences persisted locally.

## Iteration history

1. Initial captures exposed narrow-layout overflows, an unstable first-frame avatar, oversized map pins, and content hidden behind the bottom navigation.
2. Responsive logo/card/header constraints, deterministic image preloading, fixed pin constraints, and compact section sizing removed those defects.
3. Final side-by-side pass aligned active tabs, made all four filters visible, kept reserve/navigation actions visible, and fit the complete profile settings set in the target viewport.

## Residual differences

- System status-bar chrome belongs to the host device and is intentionally absent from Flutter golden captures.
- Dynamic demo content is internally consistent across screens even where a reference mockup used a different parking name or availability count.
- The route is intentionally simulated and omits non-functional zoom/step controls from the static reference.

No actionable P0, P1, or P2 findings remain.

## Final result

passed
