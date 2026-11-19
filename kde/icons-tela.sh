#!/usr/bin/env bash
# Clouva icons: Tela-circle (round, phone-like) with fixed blue folders.
# Rollback: set Icons Theme back to breeze (kdeglobals, kde-material-you-colors config).
set -euo pipefail
src="${XDG_CACHE_HOME:-$HOME/.cache}/clouva/tela-circle"
mkdir -p "$(dirname "$src")" "$HOME/.local/share/icons"
[ -d "$src" ] || git clone -q --depth 1 https://github.com/vinceliuice/Tela-circle-icon-theme $src
(cd "$src" && ./install.sh -c standard >/dev/null)
cd ~/.local/share/icons
python3 - <<'PY'
import re, pathlib
for t in ["Tela-circle", "Tela-circle-dark", "Tela-circle-light"]:
    for f in pathlib.Path(t).rglob("*folder*.svg"):
        if f.is_symlink(): continue
        s = f.read_text()
        if 'ColorScheme-Highlight' not in s: continue
        def fix(m):
            e = m.group(0).replace('class="ColorScheme-Highlight"', '').replace('fill="currentColor"', 'fill="#4f8ff7"')
            if 'fill=' not in e: e = e.replace('<' + m.group(1), '<' + m.group(1) + ' fill="#4f8ff7"', 1)
            return e
        f.write_text(re.sub(r'<([a-zA-Z]+)\b[^>]*class="ColorScheme-Highlight"[^>]*>', fix, s))
PY
for t in Tela-circle Tela-circle-dark Tela-circle-light; do gtk-update-icon-cache -f -q $t; done
[ -f ~/.config/kde-material-you-colors/config.conf ] && sed -i 's/^iconslight = .*/iconslight = Tela-circle/; s/^iconsdark = .*/iconsdark = Tela-circle-dark/' ~/.config/kde-material-you-colors/config.conf
rm -f ~/.cache/icon-cache.kcache
