#!/usr/bin/env bash
# Install Clouva GTK layer from this repo dir into ~/.local (no sudo).
set -euo pipefail
src="$(cd "$(dirname "$0")" && pwd)"
dst="$HOME/.local/share/themes/Clouva"
mkdir -p "$dst/gtk-3.0" "$dst/gtk-4.0" "$HOME/.local/bin"
install -m644 "$src/index.theme" "$dst/index.theme"
for v in gtk-3.0 gtk-4.0; do
  for f in "$src/$v"/*.css; do install -m644 "$f" "$dst/$v/"; done
  # adw-gtk3 assets (checkboxes etc.) resolve relative to the importing theme dir
  for b in /usr/share/themes/adw-gtk3 "$HOME/.local/share/themes/adw-gtk3"; do
    [ -d "$b/$v/assets" ] && { ln -sfn "$b/$v/assets" "$dst/$v/assets"; break; }
  done
done
install -m755 "$src/bin/clouva-gtk-sync" "$HOME/.local/bin/clouva-gtk-sync"
"$HOME/.local/bin/clouva-gtk-sync" "$@"
