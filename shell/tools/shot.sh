#!/usr/bin/env bash
# Quick screenshot helper for shell polish work.
# Usage: shot.sh <name> [qs|notif|none] [crop WxH+X+Y]
#   qs    -> toggles Clouva Quick Settings (widget 698) open, shoots, closes
#   notif -> toggles the notifications applet (widget 594) open, shoots, closes
set -u
name=$1; mode=${2:-none}; crop=${3:-}
dir=${CLOUVA_TMP:-${TMPDIR:-/tmp}/clouva-shell-tmp}
mkdir -p "$dir"
out="$dir/$name-$(date +%H%M%S).png"
toggle() {
  qdbus6 org.kde.kglobalaccel /component/plasmashell \
    org.kde.kglobalaccel.Component.invokeShortcut "activate widget $1" >/dev/null 2>&1
}
case $mode in
  qs) toggle 698; sleep 1.0 ;;
  notif) toggle 594; sleep 1.0 ;;
esac
spectacle -b -n -f -o "$out" >/dev/null 2>&1
sleep 0.6
case $mode in
  qs) toggle 698 ;;
  notif) toggle 594 ;;
esac
if [ -n "$crop" ]; then
  magick "$out" -crop "$crop" +repage "$out"
fi
echo "$out"
