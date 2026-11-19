#!/usr/bin/env bash
# Clouva: rounded Qt style (Klassy), 16px window corners + soft shadows, fluid KWin animations.
#   apply-rounded.sh             Klassy style + KWin animations
#   apply-rounded.sh --no-klassy only the KWin animations (distros without Klassy: Breeze style stays)
# Rollback: cp ~/.config/{kdeglobals,kwinrc}.bak-rounded ~/.config/ ; cp ~/.config/klassy/klassyrc.bak-rounded ~/.config/klassy/klassyrc ; qdbus6 org.kde.KWin /KWin reconfigure
set -e
kwriteconfig6 --file kdeglobals --group KDE --key AnimationDurationFactor 0.85
if [ "${1:-}" != "--no-klassy" ]; then
  mkdir -p ~/.config/klassy
  kwriteconfig6 --file kdeglobals --group KDE --key widgetStyle Klassy
  cp "$(dirname "$0")/klassyrc" ~/.config/klassy/klassyrc
fi
for p in scale magiclamp wobblywindows windowaperture slide fadingpopups slidingpopups blur; do kwriteconfig6 --file kwinrc --group Plugins --key ${p}Enabled true; done
kwriteconfig6 --file kwinrc --group Plugins --key squashEnabled false
kwriteconfig6 --file kwinrc --group Effect-wobblywindows --key Stiffness 18
kwriteconfig6 --file kwinrc --group Effect-wobblywindows --key Drag 88
kwriteconfig6 --file kwinrc --group Effect-wobblywindows --key MoveFactor 6
kwriteconfig6 --file kwinrc --group Effect-wobblywindows --key ResizeWobble false
kwriteconfig6 --file kwinrc --group Effect-magiclamp --key AnimationDuration 280
{ qdbus6 org.kde.KWin /KWin reconfigure || qdbus-qt6 org.kde.KWin /KWin reconfigure; } >/dev/null 2>&1 || true
