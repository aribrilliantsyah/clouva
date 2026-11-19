#!/usr/bin/env bash
# Remove what install.sh added. Does NOT uninstall packages, and leaves your wallpapers,
# ~/.config/clouva and the kde-material-you-colors backup alone (pass --purge to remove those too).
set -uo pipefail
PURGE=0; [ "${1:-}" = "--purge" ] && PURGE=1
DIR="$(cd "$(dirname "$0")" && pwd)"
# Sandbox HOME (tests): systemctl/kpackagetool6/plasma-apply-lookandfeel act on the LIVE session, not on $HOME.
REAL_HOME="$(getent passwd "$(id -u)" | cut -d: -f6)"; SANDBOX=0
if [ "$HOME" != "$REAL_HOME" ]; then SANDBOX=1; echo "!! HOME=$HOME is not the real home ($REAL_HOME): only files under HOME are removed, live session untouched"; fi
UNITS="$HOME/.config/systemd/user"; BIN="$HOME/.local/bin"; PLASMA="$HOME/.local/share/plasma"
echo "==> stopping services"
for u in clouva-bar clouva-kmyc clouva-clip-text clouva-clip-image clouva-heal.path clouva-heal; do
  [ $SANDBOX = 1 ] || systemctl --user disable --now "$u" >/dev/null 2>&1
done
rm -f "$UNITS"/clouva-*.service "$UNITS"/clouva-*.path "$UNITS/plasma-plasmashell.service.d/clouva-qml.conf"
rmdir "$UNITS/plasma-plasmashell.service.d" 2>/dev/null
rm -f "$HOME/.config/plasma-workspace/env/clouva-qml.sh" "$HOME/.config/plasma-workspace/env/clouva-klassy.sh" "$HOME/.config/plasma-workspace/env/clouva-qt5.sh"
[ $SANDBOX = 1 ] || systemctl --user daemon-reload 2>/dev/null

echo "==> helpers"
for f in "$BIN"/*; do
  [ -L "$f" ] && case "$(readlink "$f")" in "$DIR"/*) rm -f "$f" ;; esac
done

echo "==> plasmoids / themes"
for p in "$DIR"/shell/plasmoids/*; do [ $SANDBOX = 1 ] && break; kpackagetool6 -t Plasma/Applet -r "$(basename "$p")" >/dev/null 2>&1; done
rm -rf "$PLASMA/desktoptheme/Clouva" "$PLASMA/look-and-feel/org.clouva.material."{light,dark} \
       "$PLASMA/shells/org.kde.plasma.desktop" "$HOME/.local/opt/clouva-qml" "$HOME/.local/opt/kmyc" "$HOME/.local/opt/klassy" \
       "$HOME/.local/opt/clouva" "$HOME/.local/share/applications/"{org.clouva.pix,org.clouva.themefade,clouva-ask,clouva-wallpaper}.desktop \
       "$HOME/.local/share/themes/Clouva" "$HOME/.local/share/konsole/Clouva.profile"

echo "==> restoring defaults"
# only touch the desktop theme if Clouva is what is active (never on a system that never had it)
_laf="$(kreadconfig6 --file kdeglobals --group KDE --key LookAndFeelPackage 2>/dev/null)"
_pth="$(kreadconfig6 --file plasmarc --group Theme --key name 2>/dev/null)"
if [ $SANDBOX = 0 ] && { case "$_laf" in org.clouva.*) true ;; *) false ;; esac || [ "$_pth" = Clouva ]; }; then
  plasma-apply-lookandfeel -a org.kde.breeze.desktop >/dev/null 2>&1
  kwriteconfig6 --file plasmarc --group Theme --key name default
  kwriteconfig6 --file kdeglobals --group KDE --key widgetStyle Breeze
  echo "  desktop theme reset to Breeze"
else echo "  Clouva theme not active: desktop theme left alone"; fi
[ -f "$HOME/.config/kde-material-you-colors/config.conf.bak-clouva" ] && \
  mv -f "$HOME/.config/kde-material-you-colors/config.conf.bak-clouva" "$HOME/.config/kde-material-you-colors/config.conf"
if [ $PURGE = 1 ]; then rm -rf "$HOME/.config/clouva" "$HOME/.cache/clouva" "$HOME/.local/share/wallpapers/Clouva-"*; fi
echo "Panels created by Clouva (bottom shelf, top strip) are kept: remove them from the panel edit mode."
[ -e /usr/share/sddm/themes/clouva ] || [ -e /usr/libexec/clouva/clouva-sddm-apply ] || [ -e /usr/share/polkit-1/actions/org.clouva.sddm-apply.policy ] && \
  echo "SDDM theme + root helper + polkit action (need root): sudo $DIR/sddm/uninstall.sh   (SDDM/polkit packages stay)"
echo "Done. Restart plasmashell: systemctl --user restart plasma-plasmashell.service"
