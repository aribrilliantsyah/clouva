#!/usr/bin/env bash
# Build Plasma wallpaper packages (day images/ + night images_dark/) for each variant.
set -euo pipefail
here=$(cd "$(dirname "$0")" && pwd)
dest=~/.local/share/wallpapers
for v in sunrise lagoon meadow; do
  pkg="$dest/Clouva-${v^}"
  mkdir -p "$pkg/contents/images" "$pkg/contents/images_dark"
  python3 "$here/waves.py" "$v"       "$pkg/contents/images/3840x2160.png" 3840 2160 >/dev/null
  python3 "$here/waves.py" "$v-night" "$pkg/contents/images_dark/3840x2160.png" 3840 2160 >/dev/null
  magick "$pkg/contents/images/3840x2160.png" -resize 400x225 "$pkg/contents/screenshot.png"
  cat > "$pkg/metadata.json" <<JSON
{ "KPlugin": { "Id": "Clouva-${v^}", "Name": "Clouva ${v^}", "License": "CC0-1.0",
  "Authors": [{ "Name": "ordinary" }] } }
JSON
  echo "built $pkg"
done
