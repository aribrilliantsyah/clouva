# Material 3 audit (2026-12-08)

Reference: skill `material-design-3` (gdlbo/material-skill) — `style-tokens.md`, `design-foundations.md`.
Live scheme source: `/tmp/kde-material-you-colors-$USER.json` (kmyc writes the full M3 scheme incl. surfaceContainer tiers).

## Color — not M3 roles

| Where | Now | M3 role |
| --- | --- | --- |
| `shell/qs/Theme.qml`, `shell/plasmoids/*/M3.qml` | roles approximated from kdeglobals: `primaryContainer = mix(primary, surface, .78)`, `containerHighest = mix(alt, primary, .14)`, `fgOnContainer = mix(black, primary, .25)` | read `primaryContainer/onPrimaryContainer`, `surfaceContainer{,High,Highest}` straight from the kmyc JSON (live light: `#5da2ff`/`#002348`, `#dfe4fc`/`#dae2ff`/`#d2dcff`) |
| same | `fgVariant = alpha(fg, .72)`, `fgDim = alpha(fg, .5)` | `onSurfaceVariant` (`#4d5a81`) — opaque role, not alpha text |
| same | `outline = alpha(fg, .12)` | `outlineVariant` (`#9eacd7`) for quiet separation, `outline` for real boundaries |
| `Theme.qml` `error`, quicksettings `main.qml:274` | `#d93025` (Google red, hardcoded) | `error` (`#b01924`) / `onError` |
| `common/Tip.qml` + 8 copies | `#303034`/`#e4e2e6`, text `#f2f0f4`/`#1b1b1f` | plain tooltip = `inverseSurface` / `inverseOnSurface` |
| quicksettings `PillSlider.qml:63` | `mix(primary, black, .15)` in light | `primary` track, `onPrimary` icon |
| media `main.qml:43,49,108,114` | `white`, `#1b1b1f` on controls | `onPrimary`/`primary` for the filled play button; white text only over the artwork scrim (allowed: localized media scrim) |
| `theme/gtk-4.0/clouva.css:38` | active window ring `alpha(primary, .38)` | no coloured ring; window boundary = shadow only (or `outlineVariant`) |

## Shadow / depth — not M3

M3: stationary hierarchy = tonal surface, shadow only for real overlap (menu, dialog, popup). No coloured shadows, no large blur.

| Where | Now | Fix |
| --- | --- | --- |
| `common/Card.qml` + 8 copies (desktop widgets) | drop shadow on every stationary card | remove shadow; use `surfaceContainerLow/Container` (level 0–1 tonal) |
| `Tip.qml` ×9 | shadow on tooltip | plain tooltip has no elevation — remove |
| `shell/qs/Popup.qml` | `alpha(container, popupOpacity)` + 1px outline + heavy shadow (blur 36, α .55 dark) | opaque `surfaceContainer`, keep one boundary: soft level-2 shadow (≈ 3dp, α ≤ .2), drop outline |
| media `main.qml:63` | shadow under the play button | filled button, no shadow |
| `clouva.css:38,41` | 2 stacked shadows (6/14 px + 14/36 px, α .2–.26) + ring | single level-3 window shadow |
| Klassy `ShadowStrengthActive=90`, `ShadowLarge` | very strong window shadow | `ShadowMedium`, strength ~55 |

## Shape

Radii in `shell/qs` are ad hoc (14, 17, 18, 20, 22, 24). M3 scale: 4 / 8 / 12 / 16 / 20 / 28 / 32 / full. Suggested map: chips/tiles 12 → 16, popups 24 → 28, small controls 8, pills full.

## Already M3

- GTK4 layer: tonal containers, no blur, pill buttons, emphasized easing, `secondaryContainer` buttons.
- Bar dynamic tint and transparent bar (system UI overlay — allowed exception).
