#!/usr/bin/env bash
# Load each plasmoid in plasmawindowed, screenshot it, collect QML errors from the journal.
# Usage: test-plasmoid.sh <id> [seconds]
id=$1; t=${2:-7}
d=${CLOUVA_TMP:-${TMPDIR:-/tmp}/clouva-shell-tmp}; mkdir -p "$d"
out=$d/pw-${id##*.}-$(date +%H%M%S).png
since=$(date '+%Y-%m-%d %H:%M:%S')
systemd-run --user --collect --quiet --unit="pw-${id##*.}-$RANDOM" -p RuntimeMaxSec=$((t+4)) plasmawindowed "$id"
sleep "$t"
spectacle -b -n -a -o "$out" >/dev/null 2>&1
sleep 2
journalctl --user --since "$since" --no-pager -o cat | grep -E "$id|qml|QML" | grep -v splitdigitalclock | head -20
echo "shot: $out"
