#!/usr/bin/env bash
# Clouva shell installer: plasmoids (user-local), theme svgs, helper scripts.
# Usage: install.sh [plasmoid-dir-name ...]   (default: all)
set -euo pipefail
HERE="$(cd "$(dirname "$0")" && pwd)"
cd "$HERE"

# 1. theme
python3 theme/gen_theme.py >/dev/null
cp theme/metadata.json theme/plasmarc "$HOME/.local/share/plasma/desktoptheme/Clouva/" 2>/dev/null || true

# 2. helper scripts
mkdir -p "$HOME/.local/bin"
for f in bin/*; do
  chmod +x "$f"
  ln -sf "$HERE/$f" "$HOME/.local/bin/$(basename "$f")"
done
[ -d applications ] && { mkdir -p "$HOME/.local/share/applications"; cp applications/*.desktop "$HOME/.local/share/applications/"; }

# 3. plasmoids (shared M3.qml copied into each)
targets=("$@")
[ ${#targets[@]} -eq 0 ] && targets=($(ls plasmoids))
for p in "${targets[@]}"; do
  d="plasmoids/$p"
  cp common/*.qml "$d/contents/ui/"
  if kpackagetool6 -t Plasma/Applet -l 2>/dev/null | grep -qx "$p"; then
    kpackagetool6 -t Plasma/Applet -u "$d" >/dev/null && echo "updated $p"
  else
    kpackagetool6 -t Plasma/Applet -i "$d" >/dev/null && echo "installed $p"
  fi
done
