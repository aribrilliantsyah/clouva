# Clouva radius guide (Apple-style concentric corners)

Rule: **inner radius = outer radius − padding** (min 6). Controls shorter than ~44px = capsule (`height/2`).

| Surface | Radius | Padding | Inner items |
|---|---|---|---|
| Windows (Klassy `WindowCornerRadius`) | 16 | – | – |
| Plasma popups / notifications (`dialogs/background.svg`) | 16 | 8 | 8 (list items, notif rows) |
| Desktop widget cards (`Card.qml`, `widgets/background.svg`) | 24 | 16 | 8 (`m3.radiusInner`) |
| Tooltips | 8 | – | – |
| Buttons, chips, sliders, tiles | capsule | – | – |

Source of truth: `shell/common/M3.qml` (QML) and `shell/theme/gen_theme.py` (Plasma SVG). Re-run `shell/install.sh`.
