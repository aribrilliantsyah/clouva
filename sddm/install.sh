#!/bin/sh
# Install Clouva SDDM theme. Run with: sudo ./install.sh [light|dark]
# Copies the theme to /usr/share/sddm/themes/clouva, sets [Theme] Current, and installs the root helper
# + polkit action so the wallpaper picker can later update the login wallpaper with an admin password prompt.
set -eu
VARIANT="${1:-light}"
case "$VARIANT" in light|dark) ;; *) echo "usage: $0 [light|dark]" >&2; exit 1;; esac
[ "$(id -u)" -eq 0 ] || { echo "run with sudo" >&2; exit 1; }
SRC="$(cd "$(dirname "$0")" && pwd)/clouva"
DST=/usr/share/sddm/themes/clouva
CONF=/etc/sddm.conf.d/kde_settings.conf
# Backups must live OUTSIDE sddm.conf.d: SDDM reads every file there, in name order, so a
# "kde_settings.conf.bak-*" sorts after the real file and its old Current= wins.
BAKDIR=/etc/sddm.conf.bak.d
# Record what did not exist before, so sddm/uninstall.sh can put a bare system back exactly as it was.
STATE=/usr/libexec/clouva/install.state
if [ ! -f "$STATE" ]; then
  prev=""; [ -f "$CONF" ] && prev="$(sed -n '/^\[Theme\]/,/^\[/{s/^Current=//p}' "$CONF" | head -1)"
  mk() { [ -e "$1" ] && echo 0 || echo 1; }
  _st="created_sddm=$(mk /usr/share/sddm)
created_themes=$(mk /usr/share/sddm/themes)
created_confd=$(mk /etc/sddm.conf.d)
created_conf=$(mk "$CONF")
created_polkit=$(mk /usr/share/polkit-1/actions)
prev_theme=$prev"
fi
mkdir -p /usr/share/sddm/themes /etc/sddm.conf.d /usr/share/polkit-1/actions
rm -rf "$DST"; mkdir -p "$DST"
cp -r "$SRC"/. "$DST"/
printf '[General]\nvariant=%s\n' "$VARIANT" > "$DST/theme.conf"
chmod -R a+rX "$DST"
# root-owned helper + polkit action: clouva-lock-sync updates the login wallpaper via pkexec
# (admin password prompt), so the theme dir itself stays root-owned and is never user-writable.
HERE="$(cd "$(dirname "$0")" && pwd)"
chown -R root:root "$DST"
install -d -m 755 -o root -g root /usr/libexec/clouva
[ -z "${_st:-}" ] || printf '%s\n' "$_st" > "$STATE"
install -m 755 -o root -g root "$HERE/clouva-sddm-apply" /usr/libexec/clouva/clouva-sddm-apply
install -m 644 -o root -g root "$HERE/org.clouva.sddm-apply.policy" /usr/share/polkit-1/actions/org.clouva.sddm-apply.policy
[ -f "$CONF" ] && { install -d -m 755 "$BAKDIR"; cp -a "$CONF" "$BAKDIR/$(basename "$CONF").bak-$(date +%s)"; }
# move stray backups left inside sddm.conf.d by older versions
for b in "$CONF".bak-*; do [ -f "$b" ] && { install -d -m 755 "$BAKDIR"; mv "$b" "$BAKDIR/"; }; done
[ -f "$CONF" ] || : > "$CONF"
if grep -q '^\[Theme\]' "$CONF"; then
  sed -i '/^\[Theme\]/,/^\[/{s/^Current=.*/Current=clouva/}' "$CONF"
else
  printf '\n[Theme]\nCurrent=clouva\n' >> "$CONF"
fi
grep -A3 '^\[Theme\]' "$CONF"
echo "OK: SDDM theme clouva ($VARIANT). Berlaku di login berikutnya."
