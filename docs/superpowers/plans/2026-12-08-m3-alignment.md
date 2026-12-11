# Clouva Material 3 Alignment Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Every Clouva surface (status bar, SDDM, lockscreen, launcher and other plasmoids, GTK3/4, Qt/Klassy, GNOME/Flatpak apps) uses the same Material 3 color roles, shape scale and elevation rules from one live palette.

**Architecture:** One generator (`clouva-palette`) turns the kde-material-you-colors JSON into `~/.cache/clouva/palette.json` (light + dark role sets + active mode). A shared QML singleton module `org.clouva.m3` (`Tokens`) reads that file and exposes roles, shape and elevation; the Quickshell bar, the plasmoids and the lockscreen consume it. GTK, Qt5, Klassy, the Plasma desktoptheme and SDDM get the same values through their existing sync scripts, which now import the shared Python loader.

**Tech Stack:** Python 3.14 (stdlib `unittest`, no pytest installed), QML / Qt 6.12 (`qmltestrunner`, `qmllint` at `/usr/lib/qt6/bin`), Quickshell, KDE Plasma 6.8 / KWin / Klassy, GTK3 (adw-gtk3) + GTK4/libadwaita CSS, SDDM 0.21 (Qt6 greeter), Flatpak.

**Spec:** `docs/m3-audit.md` (findings) + `~/.agents/skills/material-design-3/references/{style-tokens.md,design-foundations.md}` (rules).

## Global Constraints

- Color source of truth: `/tmp/kde-material-you-colors-$USER.json` → `schemes.{light,dark}`; fallback chain stays `json → ~/.local/share/color-schemes/MaterialYou{Light,Dark}.colors → builtin()` (as in `theme/bin/clouva-gtk-sync`).
- No hardcoded hex, `"white"`, `"black"`, `Qt.rgba(0,0,0,…)`/`Qt.rgba(1,1,1,…)` or `mix(…, "#000000", …)` in QML/CSS except: palette fallbacks inside `Tokens.qml`/`clouva_palette.py`, the shadow color (role `shadow`), and the scrim over media artwork.
- Text never uses alpha to fake a role: secondary text = `onSurfaceVariant`, separators = `outlineVariant`, boundaries = `outline`.
- Shape scale (px): `none 0 · xs 4 · s 8 · m 12 · l 16 · xl 28 · full = height/2`. Mapping: windows 16 (l) · bar popups, desktop widget cards, lockscreen card, dialogs 28 (xl) · items inside a 28 card with 16 padding 12 (m) · list rows/notification rows 12 (m) · chips/menu items 8 (s) · plain tooltip 4 (xs) · buttons, search fields, sliders, toggles full.
- Elevation (shadow only for real overlap): level 0 = none (desktop cards, tooltips, bar, buttons) · level 2 = popups/menus: one shadow, `shadow` role α 0.15 light / 0.30 dark, blur radius 8px, y-offset 2px · level 3 = windows/dialogs/lockscreen card: α 0.20 / 0.35, blur 16px, y 4px. Never a shadow + outline + contrasting container on the same boundary.
- Containers are opaque. Exceptions: the transparent top bar (`Cfg.opacity` 0 over wallpaper) and the lockscreen/SDDM wallpaper scrim.
- State layers: hover 8%, press/focus 10%, drag 16% of the content color over the container.
- **Status bar popup open/close slide is frozen (user request):** do not edit `shell/qs/PopupHost.qml` lines 17, 49-51 (`p`, `slide` NumberAnimation, durations, `Easing.OutCubic`/`InCubic`) or 53-66 (clip box hugging the bar edge, `y: hidden + (shown - hidden) * w.p`). Tasks 3, 5 and 6 change only color, radius and shadow *inside* the sliding card. Every task touching `shell/qs` ends with `git diff --stat -- shell/qs/PopupHost.qml` → empty, plus a visual check that the popup still slides out of / back into the bar.
- Never restart `plasmashell` or `kwin_wayland` in the live session. Bar: `systemctl --user restart clouva-bar` is safe. Plasmoids: `shell/tools/test-plasmoid.sh <id>`. Lockscreen/plasmashell/env changes: ask the user to log out and in.
- Screenshots: `WAYLAND_DISPLAY=wayland-1 XDG_RUNTIME_DIR=/run/user/1000 DISPLAY=:1 ~/.local/opt/clouva/clouva-pix ~/.openclaw/workspace/tmp/cap.py x y w h <unique-name>.png`.
- zsh: quote globs (`--include='*.qml'`), no `pkill -f`. Git author `aribrilliantsyah <ariardiansyah101@gmail.com>`; commit per task, push at the end.

## Review Focus

0. Status bar popup slide animation unchanged (frozen by user). Pinned by the `PopupHost.qml` diff check in Tasks 3, 5, 6 and the Task 13 visual check.
1. Light ↔ dark toggle from Quick Settings: bar, open popups, plasmoids and GTK apps follow within 3 s with no stale mixed palette. Pinned by Task 2 `test_modeSwitchReloads` and Task 13 matrix.
2. Fresh install / `/tmp` wiped after reboot (no kmyc JSON yet): everything renders with the builtin palette instead of black/transparent. Pinned by Task 1 `test_missing_json_falls_back` and Task 2 `test_missingFileKeepsFallback`.
3. Palette file half-written while being read (kmyc hook writing): Tokens keeps the previous palette. Pinned by Task 1 `test_atomic_write` and Task 2 `test_corruptFileKeepsPrevious`.
4. SDDM runs as user `sddm` with no access to `~/.cache`: login screen still uses the user's last palette. Pinned by Task 9 `test_theme_conf_has_all_roles`.
5. libadwaita Flatpak apps ignore `~/.config/gtk-4.0`: they must still get the Clouva colors. Pinned by Task 11 override check.

---

### Task 1: Shared palette loader + `clouva-palette` generator

**Files:**
- Create: `theme/lib/clouva_palette.py`
- Create: `theme/bin/clouva-palette`
- Modify: `theme/bin/clouva-gtk-sync:22-130` (drop `from_json`/`from_colors`/`builtin`/`palette`, import from the lib)
- Modify: `kde/clouva-on-change` (call `clouva-palette` first, before gtk-sync)
- Modify: `install.sh` (symlink `clouva-palette` into `~/.local/bin`, like the other theme bins)
- Test: `tests/test_palette.py`

**Interfaces:**
- Produces:
  - `ROLES: tuple[str, ...]` = every key `builtin()["light"]` has (surface, surfaceContainerLowest…Highest, onSurface, onSurfaceVariant, outline, outlineVariant, primary, onPrimary, primaryContainer, onPrimaryContainer, secondaryContainer, onSecondaryContainer, tertiaryContainer, onTertiaryContainer, error, onError, errorContainer, onErrorContainer, inverseSurface, inverseOnSurface, inversePrimary, positive, on_positive, neutral, on_neutral) + `shadow`, `scrim`.
  - `load() -> tuple[dict[str, dict[str, str]], str]` — `({"light": roles, "dark": roles}, source)`, source ∈ `"json" | "colors" | "builtin"`; every role present, values lowercase `#rrggbb`.
  - `active_mode() -> str` — `"dark"` if kdeglobals `[General] ColorScheme` contains `Dark`, else `"light"`.
  - `write_cache(path: pathlib.Path) -> bool` — writes `{"mode", "source", "light", "dark"}` via temp file + `os.replace`; returns True if content changed.
  - CLI `clouva-palette [--print] [--quiet]` writes `~/.cache/clouva/palette.json`.

- [ ] **Step 1: Write failing tests** in `tests/test_palette.py` (`unittest`, env `CLOUVA_KMYC_JSON`, `CLOUVA_SCHEMES_DIR`, `CLOUVA_KDEGLOBALS` let tests point at fixtures in `tests/fixtures/`):
  - `test_json_source_has_all_roles`: fixture = copy of the live kmyc JSON → `source == "json"`, `set(ROLES) <= set(pal["light"])`, `pal["light"]["primary"] == "#0059a9"`, `pal["light"]["inverseSurface"] == "#000c2c"`.
  - `test_missing_json_falls_back`: nonexistent JSON + empty schemes dir → `source == "builtin"`, `pal["dark"]["surface"] == "#121316"`.
  - `test_active_mode`: kdeglobals fixture `ColorScheme=MaterialYouDark` → `"dark"`; `MaterialYouLight` → `"light"`.
  - `test_atomic_write`: `write_cache(p)` twice → second returns False; no `*.tmp` left in the dir; `json.load` round-trips.
- [ ] **Step 2: Run** `python3 -m unittest tests.test_palette -v` → FAIL (`ModuleNotFoundError: clouva_palette`).
- [ ] **Step 3: Implement** the lib by moving the three loaders out of `clouva-gtk-sync` unchanged, add `shadow`/`scrim` (`#000000` when missing) and the env overrides; `clouva-gtk-sync` does `sys.path.insert(0, <repo>/theme/lib)` resolved through `os.path.realpath(__file__)` (it runs via a `~/.local/bin` symlink).
- [ ] **Step 4: Run** the tests → PASS; then `clouva-gtk-sync --quiet && clouva-palette --print | head -3` → prints `"mode": "light"` and `"source": "json"`; `git diff --stat ~/.config/gtk-4.0` style check: `md5sum ~/.config/gtk-4.0/clouva-colors.css` unchanged before/after.
- [ ] **Step 5: Commit** `feat(palette): shared M3 palette loader and clouva-palette cache`.

### Task 2: QML module `org.clouva.m3` (`Tokens` singleton)

**Files:**
- Create: `shell/m3/qmldir` (`module org.clouva.m3` / `singleton Tokens 1.0 Tokens.qml`)
- Create: `shell/m3/Tokens.qml`
- Modify: `install.sh` (symlink `~/.local/opt/clouva-qml/org/clouva/m3 -> $DIR/shell/m3`), `theme/qml-override/clouva-qml.conf` and `~/.config/plasma-workspace/env/clouva-qml.sh` writer (add `QML_XHR_ALLOW_FILE_READ=1`), `systemd/clouva-bar.service` (add `Environment=QML_IMPORT_PATH=%h/.local/opt/clouva-qml` and `QML_XHR_ALLOW_FILE_READ=1`)
- Test: `tests/qml/tst_tokens.qml`, fixtures `tests/fixtures/palette-{light,dark,corrupt}.json`

**Interfaces:**
- Consumes: Task 1 cache format.
- Produces (`import org.clouva.m3`):
  - `property url source` (default `StandardPaths.writableLocation(GenericCacheLocation) + "/clouva/palette.json"`), `property int pollMs: 1500`, `readonly property bool dark`, `readonly property string paletteSource`.
  - One `readonly property color` per role in Task 1 `ROLES` (camelCase, `on_positive` → `onPositive`), resolved for the active mode.
  - Shape: `shapeXs 4, shapeS 8, shapeM 12, shapeL 16, shapeXl 28`, `function full(h: real): real`.
  - `function state(content: color, base: color, level: string): color` — level `"hover"|"press"|"drag"` → 0.08/0.10/0.16 overlay.
  - `function elevation(level: int): var` → `{ enabled, color, blur, yOffset }` with the Global Constraints values (blur in px; callers map to `MultiEffect.shadowBlur = blur / blurMax` with `blurMax: 32`).
  - `function reload()`.

- [ ] **Step 1: Write failing QML tests** (`TestCase`, set `Tokens.source` to a fixture):
  - `test_rolesFromFile`: light fixture → `compare(String(Tokens.primary), "#0059a9")`, `Tokens.dark === false`.
  - `test_modeSwitchReloads`: switch `source` to the dark fixture, `Tokens.reload()` → `Tokens.dark === true`, `String(Tokens.surface)` equals the fixture's dark surface.
  - `test_missingFileKeepsFallback`: nonexistent path → `paletteSource === "builtin"`, `String(Tokens.surface) === "#faf9fd"`.
  - `test_corruptFileKeepsPrevious`: load light, then corrupt fixture → `primary` still `#0059a9`.
  - `test_elevation`: `elevation(0).enabled === false`; `elevation(2).blur === 8 && elevation(2).yOffset === 2`; `elevation(3).blur === 16`.
  - `test_state`: `state("#000000", "#ffffff", "hover")` ≈ `Qt.rgba(0.92,0.92,0.92,1)` (fuzzyCompare 0.01).
- [ ] **Step 2: Run** `mkdir -p tests/qml/imports/org/clouva && ln -sfn ../../../../../shell/m3 tests/qml/imports/org/clouva/m3`, then `QML_XHR_ALLOW_FILE_READ=1 QT_QPA_PLATFORM=offscreen /usr/lib/qt6/bin/qmltestrunner -import tests/qml/imports -input tests/qml` → FAIL (`module "org.clouva.m3" is not installed`).
- [ ] **Step 3: Implement** `Tokens.qml` as `pragma Singleton` `QtObject`: synchronous `XMLHttpRequest` GET on `source` inside `reload()`, `JSON.parse` in try/catch, apply only if every role is present; a `Timer` calls `reload()` every `pollMs`; builtin light/dark copied from `clouva_palette.builtin()`.
- [ ] **Step 4: Run** tests → PASS; `/usr/lib/qt6/bin/qmllint -I tests/qml/imports shell/m3/Tokens.qml` → no warnings.
- [ ] **Step 5: Commit** `feat(m3): org.clouva.m3 Tokens singleton fed by palette cache`. Tell the user one logout/login is needed for the env vars before Tasks 3–8 show up live in plasmashell/lockscreen (the bar only needs `systemctl --user daemon-reload && systemctl --user restart clouva-bar`).

### Task 3: Status bar theme on Tokens

**Files:**
- Modify: `shell/qs/Theme.qml` (keep the property names the 64 call sites use, map them onto Tokens; drop the kdeglobals `FileView` + poll timer)
- Modify: `shell/qs/BarTint.qml:20`, `shell/qs/Bar.qml:27,46`, `shell/qs/Cfg.qml:21`, `shell/qs/Settings.qml:53`, `shell/qs/ModNotif.qml:19`
- Create: `shell/m3/RoleMap.js`
- Test: `tests/qml/tst_theme_map.qml`; lint script `tests/check-hex.sh`

**Interfaces:**
- Consumes: Task 2 `Tokens`.
- Produces: `Theme` keeps `surface, primary, dark, fg, fgVariant, fgDim, container, containerHigh, containerHighest, primaryContainer, fgOnContainer, fgOnPrimary, trayTile, outline, error, mix(), alpha(), inkOn(), lum()`; new `outlineVariant, onError, errorContainer, inverseSurface, inverseOnSurface, secondaryContainer, onSecondaryContainer`.
  Mapping: `fg → onSurface`, `fgVariant → onSurfaceVariant`, `fgDim → outline`, `container → surfaceContainer`, `containerHigh → surfaceContainerHigh`, `containerHighest → surfaceContainerHighest`, `fgOnContainer → onPrimaryContainer`, `fgOnPrimary → onPrimary`, `trayTile → secondaryContainer`, `outline → outlineVariant`, `error → error`.
  `inkOn(bg)` returns `onSurface` or `inverseOnSurface` by `lum(bg)` (no black/white).
- `tests/check-hex.sh <path>...` exits 1 and prints `file:line` for any match of the Global Constraints forbidden patterns outside the allowed files.

- [ ] **Step 1: Write failing tests**: the legacy→role table lives in `shell/m3/RoleMap.js` (`.pragma library`, `function legacy(name: string): string`) so it is testable without Quickshell; `Theme.qml` and `common/M3.qml` both use it. `tst_theme_map.qml` asserts `legacy("fgVariant") === "onSurfaceVariant"`, `legacy("outline") === "outlineVariant"`, `legacy("trayTile") === "secondaryContainer"`. `tests/check-hex.sh shell/qs` → currently lists `Theme.qml:27-32`, `BarTint.qml:20`, `Popup.qml:19`.
- [ ] **Step 2: Run** both → FAIL / non-empty output.
- [ ] **Step 3: Implement** the mapping; `BarTint.fg` dark-tint branch → `Tokens.inverseOnSurface` on dark wallpaper tint, `onSurface` on light; remove `popupOpacity` from `Cfg` defaults and the Settings slider (popups are opaque); `ModNotif` ring uses `surfaceContainer`.
- [ ] **Step 4: Run** tests → PASS, `tests/check-hex.sh shell/qs` lists only `Popup.qml:19` (fixed in Task 5). `systemctl --user restart clouva-bar`; `journalctl --user -u clouva-bar --since -1min | grep -i "error\|warn"` → empty; screenshot bar + Quick Settings popup + notifications popup light (`bar-t3-light.png`) and after toggling dark (`bar-t3-dark.png`).
- [ ] **Step 5: Commit** `feat(bar): Theme maps onto M3 roles from Tokens`.

### Task 4: Plasmoid shared `M3.qml`/`Tip.qml`/`Card.qml` on Tokens + per-plasmoid hex sweep

**Files:**
- Modify: `shell/common/M3.qml` (same names as today, values from Tokens; mapping identical to Task 3), `shell/common/Tip.qml` (`inverseSurface`/`inverseOnSurface`, radius `shapeXs`, no shadow), `shell/common/Card.qml` (no shadow, `surfaceContainer`, radius `shapeXl`)
- Modify: `shell/plasmoids/org.clouva.quicksettings/contents/ui/PillSlider.qml:63`, `.../quicksettings/contents/ui/main.qml:274`, `shell/plasmoids/org.clouva.media/contents/ui/main.qml:43,49,63-75,108,114`, `shell/plasmoids/org.clouva.upnext/contents/ui/main.qml:130`
- Delete from git: the 8 copies `shell/plasmoids/*/contents/ui/{M3,Tip,Card}.qml` (already regenerated by `shell/install.sh` step 3 `cp common/*.qml`); add them to `.gitignore`
- Test: `tests/check-hex.sh shell/common shell/plasmoids`

**Interfaces:**
- Consumes: Task 2 `Tokens`; Task 3 mapping (same names in `M3`: `fgSurface → onSurface`, `fgSurfaceVariant → onSurfaceVariant`, `container → surfaceContainer`, `primaryContainer/fgPrimaryContainer → primaryContainer/onPrimaryContainer`, `outline → outlineVariant`, `radiusCard → shapeXl`, `radiusInner → shapeM`, `radiusWindow → shapeL`).
- Produces: `M3` adds `error, onError, inverseSurface, inverseOnSurface, outlineStrong (= outline)`.

- [ ] **Step 1: Run** `tests/check-hex.sh shell/common shell/plasmoids` → records the current list (expected: Tip/M3/Card ×9, PillSlider:63, quicksettings main:274, media, upnext:130).
- [ ] **Step 2: Implement**: low-battery tint → `m3.error`; slider track light → `m3.primary`, icon on it → `m3.onPrimary`; media play button → filled `primary`/`onPrimary`, no MultiEffect; text over artwork keeps the scrim exception (comment `// m3: media scrim exception`, which `check-hex.sh` skips); upnext dot → `m3.primary`.
- [ ] **Step 3: Run** `tests/check-hex.sh shell/common shell/plasmoids` → empty; `qmllint` on every changed file → no errors.
- [ ] **Step 4: Run** `bash shell/install.sh` then `shell/tools/test-plasmoid.sh org.clouva.<id>` for quicksettings, media, clock, weather, upnext, notes, gbutton → no `qml` errors in the printed journal lines; screenshots light and dark.
- [ ] **Step 5: Commit** `feat(plasmoids): shared M3 tokens, tonal cards, inverse tooltips`.

### Task 5: Elevation pass (popups, lockscreen cards, Plasma desktoptheme)

**Files:**
- Modify: `shell/qs/Popup.qml:12-20` (opaque `surfaceContainer`, no border, `Tokens.elevation(2)`, radius `shapeXl`)
- Modify: `shell/qs/TrayMenu.qml`, `shell/qs/NotifPopup.qml`, `shell/qs/ClipPopup.qml` only where they draw their own shadow/border (grep `shadowEnabled\|border.width`)
- Modify: `shell/theme/gen_theme.py:233-235` (`DIALOG` R=28 S=8 A=0.15, `WIDGET` S=0 A=0 (level 0), `TOOLTIP` R=4 S=0 A=0) and the module docstring; regenerate `shell/theme/build`
- Modify: `RADIUS.md` → replace the table with the Global Constraints shape + elevation tables
- Test: `tests/test_gen_theme.py`

**Interfaces:**
- Consumes: Task 2 `Tokens.elevation(level)`.
- Produces: `gen_theme.py` constants `DIALOG`, `WIDGET`, `TOOLTIP` with the values above.

- [ ] **Step 1: Write failing test** `test_widget_and_tooltip_have_no_shadow`: run `gen_theme.py <tmpdir>`, parse `widgets/background.svg` and `widgets/tooltip.svg` → no element whose id starts with `shadow-`; `dialogs/background.svg` corner radius attribute = 28.
- [ ] **Step 2: Run** `python3 -m unittest tests.test_gen_theme -v` → FAIL.
- [ ] **Step 3: Implement** the constant changes (skip the `shadow()` call when `S == 0`) and Popup.qml.
- [ ] **Step 4: Run** test → PASS; `tests/check-hex.sh shell/qs` → empty; `git diff --stat -- shell/qs/PopupHost.qml` → empty (the level-2 shadow must fit inside the existing clip box: if it gets cut at the side edges, add margin inside `Popup.qml`, never change the clip box); restart `clouva-bar`, open each bar popup (clock, quick, sys, jobs, clip, weather, tray, notifs), screenshot `popups-t5-*.png`: single soft shadow, no hairline. Desktoptheme reload needs logout — note it in the commit body.
- [ ] **Step 5: Commit** `feat(elevation): level 0 cards/tooltips, level 2 popups`.

### Task 6: Shape pass (bar + plasmoids)

**Files:**
- Modify (radius literals → Tokens shape): `shell/qs/{ClipPopup,ClockPopup,JobsPopup,NotifCard,QuickPopup,Row2,Settings,SysPopup,Tile,Toggle,TrayMenu,TrayPopup,WeatherPopup}.qml`, `shell/plasmoids/org.clouva.{notes,quicksettings,upnext}/contents/ui/*.qml`
- Test: `tests/check-radius.sh`

**Interfaces:**
- Consumes: Task 2 shape properties. Rule per literal, decided by what the item is (not by the old number): top-level popup/sheet → `shapeXl`; card, tile or row inside a popup → `shapeM` (28 − 16 padding); menu item, chip → `shapeS`; item with height ≤ 48 that is a button, toggle, slider, badge or dot → `full(height)`; 1–4 px decorations (progress ends, indicators) → `shapeXs`.
- Produces: `tests/check-radius.sh <path>...` prints every `radius: <number>` literal that is not `0`.

- [ ] **Step 1: Run** `tests/check-radius.sh shell/qs shell/plasmoids` → current list (≈45 literals).
- [ ] **Step 2: Implement** replacements per the rule; `Slide.qml`/progress tracks use `full(height)`.
- [ ] **Step 3: Run** `tests/check-radius.sh shell/qs shell/plasmoids` → empty; qmllint changed files.
- [ ] **Step 4: Run** restart `clouva-bar`, screenshots of Quick Settings, notifications, clock popup, jobs popup → corners concentric (inner = outer − padding).
- [ ] **Step 5: Commit** `feat(shape): M3 shape scale across bar and plasmoids`.

### Task 7: Clouva launcher

**Files:**
- Modify: `shell/plasmoids/org.clouva.launcher/contents/ui/main.qml` (lines 79-100 dock pill, 143-180 search field + clear button, 203-207 results container, 269-272 result rows, 318-357 app tiles, 386-388 footer)
- Test: `tests/check-hex.sh` + `tests/check-radius.sh` on the file

**Interfaces:**
- Consumes: Task 4 `M3`, Task 2 shape/state.
- Spec per part: search bar = M3 search bar (`surfaceContainerHigh`, `full`, leading icon `onSurfaceVariant`, text `onSurface`, height 48); results sheet = `surfaceContainerLow`, `shapeXl`, level 2; result row = `shapeM`, hover/press via `Tokens.state(onSurface, surfaceContainerLow, …)`, selected = `secondaryContainer`/`onSecondaryContainer`; app tile icon background `shapeL`; clear button 40×40 `full`, icon `onSurfaceVariant`.

- [ ] **Step 1: Run** both checks on the file → record current output.
- [ ] **Step 2: Implement** the spec above.
- [ ] **Step 3: Run** both checks → empty; `shell/tools/test-plasmoid.sh org.clouva.launcher 9` → no qml errors.
- [ ] **Step 4: Run** screenshots: launcher open empty, with query `fir`, keyboard-selected row, light + dark.
- [ ] **Step 5: Commit** `feat(launcher): M3 search bar, tonal results, state layers`.

### Task 8: Lockscreen (look-and-feel)

**Files:**
- Modify: `lookandfeel/org.clouva.material.light/contents/lockscreen/LockScreen.qml:24-30,80,129,140,169-174,227-230,282`
- Modify: `install.sh:133-136` (copy `light/contents/lockscreen` into the dark package too; the repo's dark package has none, the installed one was copied by hand)
- Test: `tests/check-hex.sh lookandfeel`; greeter test run

**Interfaces:**
- Consumes: Task 2 `Tokens` (available to the greeter through `QML_IMPORT_PATH` from Task 2).
- Spec: `ink → onSurface`, `inkDim → onSurfaceVariant`, `glass → surfaceContainerHigh` opaque card with `shapeXl` and `elevation(3)`; clock/date over the wallpaper keep one level-2 text shadow (exception, comment it); password field `full`, `surfaceContainerHighest`, focus = 2px `primary` border, error = `error` border + `error` text (replaces `#e5484d`); `#ff0000` at :80 → `error`; remove the other two shadows (:129/:140).

- [ ] **Step 1: Run** `tests/check-hex.sh lookandfeel` → lists lines above.
- [ ] **Step 2: Implement** the spec.
- [ ] **Step 3: Run** check → empty; `qmllint` on LockScreen.qml (unresolved `org.kde.breeze.components` import warnings are expected, no syntax errors).
- [ ] **Step 4: Run** `./install.sh --no-layout --no-start`, then `/usr/lib/kscreenlocker_greet --testing` → window shows; screenshot `lock-t8.png`; type a wrong password → error styling visible; close with Esc. Ask the user to test the real lock (Meta+L) after relogin.
- [ ] **Step 5: Commit** `feat(lockscreen): M3 roles, single elevated card`.

### Task 9: SDDM login

**Files:**
- Modify: `shell/bin/clouva-lock-sync:40-120` (`scheme()` → `clouva_palette.load()`; `--palette` writes every role in `ROLES` for the chosen variant as `role=#hex` into `theme.conf`)
- Modify: `sddm/clouva/Main.qml:9-22,65,121-162,194,252,284` (read `config.<role>` with the builtin fallbacks; radii → 28 card / full controls; single level-3 card shadow)
- Modify: `sddm/clouva/theme.conf` (default role keys = builtin light)
- Test: `tests/test_lock_sync.py`

**Interfaces:**
- Consumes: Task 1 `load()`, `ROLES`.
- Produces: `render_theme_conf(roles: dict[str, str], variant: str, keep: dict[str, str]) -> str` in `clouva-lock-sync`.

- [ ] **Step 1: Write failing test** `test_theme_conf_has_all_roles`: `render_theme_conf(load()[0]["light"], "light", {})` contains `variant=light` and `f"{r}=#"` for every `r` in `ROLES`; `keep={"background": "x.jpg"}` is preserved.
- [ ] **Step 2: Run** `python3 -m unittest tests.test_lock_sync -v` → FAIL.
- [ ] **Step 3: Implement** both files; old keys (`text`, `field`, `fieldHigh`, `textVariant`) are no longer written — Main.qml reads `onSurface`, `surfaceContainer`, `surfaceContainerHigh`, `onSurfaceVariant`.
- [ ] **Step 4: Run** test → PASS; `sddm-greeter-qt6 --test-mode --theme sddm/clouva` → window renders, screenshot `sddm-t9.png`; then `clouva-lock-sync <current wallpaper> --palette` (pkexec) and `grep -c "=#" /usr/share/sddm/themes/clouva/theme.conf` ≥ number of roles. Real login screen verified by the user at next logout.
- [ ] **Step 5: Commit** `feat(sddm): full M3 role set from shared palette`.

### Task 10: GTK3/GTK4 + libadwaita

**Files:**
- Modify: `theme/gtk-4.0/clouva.css:36-41` (single level-3 shadow from `@gos_shadow`, no `primary` ring; backdrop = level 2), tooltip rule → `@gos_inverse_surface`/`@gos_inverse_on_surface` radius 4px; radii: windows and popovers/menus 16px, dialogs 28px, `.card`/boxed lists 12px
- Modify: `theme/gtk-3.0/clouva.css` (same tooltip/menu/shadow rules where present)
- Modify: `theme/bin/clouva-gtk-sync:138-150` (emit `gos_shadow`, `gos_scrim`, `gos_error`, `gos_on_error`)
- Test: `tests/test_gtk_css.py`

**Interfaces:**
- Consumes: Task 1 roles.
- Produces: CSS color names `@gos_shadow`, `@gos_scrim`, `@gos_error`, `@gos_on_error`.

- [ ] **Step 1: Write failing tests**: `test_no_raw_black_shadow` — no `rgba(0,0,0` / `rgba(0, 0, 0` in either `clouva.css`; `test_window_single_shadow` — the `window.csd` rule's `box-shadow` value has exactly one comma-separated layer; `test_tooltip_inverse` — `tooltip` rule references `@gos_inverse_surface`.
- [ ] **Step 2: Run** `python3 -m unittest tests.test_gtk_css -v` → FAIL.
- [ ] **Step 3: Implement** CSS + sync changes.
- [ ] **Step 4: Run** tests → PASS; `clouva-gtk-sync`; open `theme/tools/gos-adw-demo.py` and `gos-gtk3-demo.py`, screenshot light + dark (also covers the untested GTK4 compact sizing); open Faugus Launcher, screenshot.
- [ ] **Step 5: Commit** `feat(gtk): M3 elevation and inverse tooltips`.

### Task 11: GNOME / Flatpak apps

**Files:**
- Modify: `theme/install.sh` (Flatpak block)
- Test: inline verification

**Interfaces:**
- Consumes: Task 10 CSS in `~/.config/gtk-4.0` and `~/.config/gtk-3.0`.
- Spec: `flatpak override --user --filesystem=xdg-config/gtk-4.0:ro --filesystem=xdg-config/gtk-3.0:ro --env=GTK_THEME=adw-gtk3` only when `flatpak` exists; install `org.gtk.Gtk3theme.adw-gtk3` and `org.gtk.Gtk3theme.adw-gtk3-dark` from flathub if missing (ask before network install when run interactively).

- [ ] **Step 1: Run** `flatpak override --user --show` → currently empty.
- [ ] **Step 2: Implement** the block.
- [ ] **Step 3: Run** `bash theme/install.sh --quiet && flatpak override --user --show` → contains both filesystem entries and `GTK_THEME=adw-gtk3`.
- [ ] **Step 4: Run** `flatpak run io.github.flattool.Warehouse` and `flatpak run org.gnome.SimpleScan`, screenshots light + dark: accent = `primary`, buttons pill `secondaryContainer`.
- [ ] **Step 5: Commit** `feat(flatpak): libadwaita apps get the Clouva palette`.

### Task 12: Qt / Klassy / Qt5

**Files:**
- Modify: `kde/klassyrc` (`ShadowSizeActive=ShadowMedium`, `ShadowStrengthActive=60`, `ShadowStrengthInactive=40`, `MenuOpacity=100`, `FrameCustomCornerRadius=12`, `WindowOutlineStyleActive=WindowOutlineNone`, `WindowOutlineStyleInactive=WindowOutlineNone`, `LookAndFeelSet` unset), `kde/clouva-on-change` (drop the outline-opacity hack once outlines are `None`)
- Modify: `theme/bin/clouva-qt5-sync` (`col()` defaults from `clouva_palette.load()`; Highlight/Link/Negative/Positive from `primary/primary/error/positive`)
- Test: `tests/test_qt5_sync.py`

**Interfaces:**
- Consumes: Task 1.

- [ ] **Step 1: Write failing test** `test_qt5_palette_uses_roles`: run qt5-sync with `HOME=<tmp>` + fixtures → generated `qt5ct/colors/Clouva.conf` contains the light `primary` and `error` hex.
- [ ] **Step 2: Run** → FAIL.
- [ ] **Step 3: Implement**; copy `kde/klassyrc` keys into `~/.config/klassy/klassyrc` with `kwriteconfig6` (merge, not overwrite), then `qdbus6 org.kde.KWin /KWin reconfigure` (reconfigure is safe; no KWin restart).
- [ ] **Step 4: Run** test → PASS; screenshots: Dolphin window (shadow), right-click menu on desktop and in Dolphin (rounded, opaque — also verifies the Klassy `ad15512` black-corner patch), a Qt5 app (`qt5ct` window).
- [ ] **Step 5: Commit** `feat(qt): Klassy level-3 shadow, opaque menus, qt5 roles`.

### Task 13: Full-surface verification + docs

**Files:**
- Create: `docs/m3-verification.md` (table: surface × light/dark → screenshot file + pass/fail + note)
- Modify: `docs/m3-audit.md` (mark each finding fixed with the commit hash), `README.md` (theming section: one palette, how to regenerate: `clouva-palette && clouva-gtk-sync`)

- [ ] **Step 1: Run** all automated checks: `python3 -m unittest discover tests -v`, `QML_XHR_ALLOW_FILE_READ=1 QT_QPA_PLATFORM=offscreen /usr/lib/qt6/bin/qmltestrunner -import tests/qml/imports -input tests/qml`, `tests/check-hex.sh shell lookandfeel sddm`, `tests/check-radius.sh shell/qs shell/plasmoids` → all pass/empty.
- [ ] **Step 2: Run** `git diff 92f7a51 -- shell/qs/PopupHost.qml` → empty; open and close the clock and Quick Settings popups and confirm by eye that the slide feels the same as before. Then do the light→dark toggle from Quick Settings; within 3 s screenshot bar + open popup + desktop widgets + a GTK4 app + Dolphin (`toggle-dark-*.png`) and back to light. Any surface still in the old mode = fail.
- [ ] **Step 3: Run** after the user's logout/login: lockscreen (Meta+L), SDDM screen (user confirms), splash/logout screens.
- [ ] **Step 4: Fill** `docs/m3-verification.md` with every result; open issues listed, not hidden.
- [ ] **Step 5: Commit** `docs: M3 alignment verification` and `git push origin main`.

## Out of scope (separate plans)

Konsole palette/`bat --theme`, `Clouva-controls`, dialog sidebar spacing, GoogleOS leftovers cleanup, jobs-bar ✕ test, Brave theme (`clouva-brave-gtk` already follows gtk-sync).
