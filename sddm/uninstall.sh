#!/bin/sh
# Remove ONLY what sddm/install.sh added (needs root): the Clouva login theme, the root helper
# /usr/libexec/clouva/clouva-sddm-apply and its polkit action. The SDDM and polkit packages are not touched.
# install.sh records what did not exist beforehand (install.state): on a bare system those files/dirs are
# removed again, on a system that already had an SDDM config the previous theme is restored.
# Run with: sudo ./uninstall.sh
set -eu
[ "$(id -u)" -eq 0 ] || { echo "run with sudo" >&2; exit 1; }
CONF=/etc/sddm.conf.d/kde_settings.conf
# Backups must live OUTSIDE sddm.conf.d: SDDM reads every file there, in name order, so a
# "kde_settings.conf.bak-*" sorts after the real file and its old Current= wins.
BAKDIR=/etc/sddm.conf.bak.d
STATE=/usr/libexec/clouva/install.state
created_sddm=0 created_themes=0 created_confd=0 created_conf=0 created_polkit=0 prev_theme=""
# shellcheck disable=SC1090
[ -f "$STATE" ] && . "$STATE"

if [ -f "$CONF" ] && grep -q '^Current=clouva$' "$CONF"; then
  if [ -z "$prev_theme" ]; then   # no state (older install): newest backup that had another theme
    for b in $(ls -1t "$BAKDIR/$(basename "$CONF")".bak-* "$CONF".bak-* 2>/dev/null); do
      v="$(sed -n '/^\[Theme\]/,/^\[/{s/^Current=//p}' "$b" | head -1)"
      if [ -n "$v" ] && [ "$v" != clouva ]; then prev_theme="$v"; break; fi
    done
  fi
  if [ -n "$prev_theme" ] && [ -d "/usr/share/sddm/themes/$prev_theme" ]; then
    sed -i "/^\[Theme\]/,/^\[/{s/^Current=clouva\$/Current=$prev_theme/}" "$CONF"; echo "SDDM theme -> $prev_theme"
  else
    sed -i '/^Current=clouva$/d' "$CONF"; echo "SDDM theme reset to the default (Current= removed)"
  fi
fi
# drop a [Theme] section left empty by the line above
if [ -f "$CONF" ]; then
  sed -i '/^\[Theme\]$/{N;/^\[Theme\]\n*$/d}' "$CONF"
  if [ "$created_conf" = 1 ] && ! grep -qE '^[^#[:space:]\[]' "$CONF"; then rm -f "$CONF"; echo "removed $CONF (created by install)"; fi
fi
# install.sh's own backups of the config: drop those identical to the restored config (or all, if install created it)
for b in "$BAKDIR/$(basename "$CONF")".bak-* "$CONF".bak-*; do
  [ -f "$b" ] || continue
  if [ "$created_conf" = 1 ] || { [ -f "$CONF" ] && [ "$(cat "$b")" = "$(cat "$CONF")" ]; }; then rm -f "$b"; fi
done

rm -rf /usr/share/sddm/themes/clouva
rm -f  /usr/share/polkit-1/actions/org.clouva.sddm-apply.policy
rm -f  /usr/libexec/clouva/clouva-sddm-apply "$STATE"
rmdir  /usr/libexec/clouva 2>/dev/null || true
[ "$created_polkit" = 1 ] && rmdir /usr/share/polkit-1/actions 2>/dev/null || true
[ "$created_confd" = 1 ]  && rmdir /etc/sddm.conf.d 2>/dev/null || true
[ "$created_themes" = 1 ] && rmdir /usr/share/sddm/themes 2>/dev/null || true
[ "$created_sddm" = 1 ]   && rmdir /usr/share/sddm 2>/dev/null || true
echo "OK: Clouva SDDM theme, helper and polkit action removed."
