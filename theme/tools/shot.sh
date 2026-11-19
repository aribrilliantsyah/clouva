#!/usr/bin/env bash
# shot.sh <cmd> <out.png> [wait]  — launch app, focus via its new window, screenshot active window, close it
set -u
cmd="$1"; out="$2"; w="${3:-3}"
$cmd >/tmp/gos-shot.log 2>&1 &
pid=$!
sleep "$w"
spectacle -b -n -a -o "$out" ; sleep 1.5
kill $pid 2>/dev/null; wait $pid 2>/dev/null
