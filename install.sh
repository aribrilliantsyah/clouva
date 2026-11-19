#!/usr/bin/env bash
# Clouva installer: Mobile-style Material You rice for KDE Plasma 6 (Wayland).
# User-level only (no sudo) except the optional SDDM theme. The repo directory is used in place
# (bin/ symlinks and the Quickshell bar point into it), so do not move it after installing.
#
#   ./install.sh [options]
#     --deps          install missing packages + fonts/icons (Arch: pacman+AUR, Fedora: dnf, Debian/Ubuntu: apt;
#                     what repos lack is fetched user-level; Quickshell is built from source on Debian/Ubuntu)
#     --no-theme      skip Plasma/GTK/Klassy/icon theming (only shell, bar, services)
#     --no-layout     do not touch Plasma panels / desktop widgets
#     --replace-panels  remove existing Plasma panels (default: keep them, add Clouva ones)
#     --wallpapers    build the Clouva wallpaper packs (needs imagemagick, ~1 min)
#     --sddm          also install the SDDM theme (asks for sudo)
#     --no-start      do not (re)start services / apply the theme now
#     -h, --help
set -euo pipefail
DIR="$(cd "$(dirname "$0")" && pwd)"
cd "$DIR"

DEPS=0 THEME=1 LAYOUT=1 REPLACE=0 WALL=0 SDDM=0 START=1
for a in "$@"; do
  case "$a" in
    --deps) DEPS=1 ;;
    --no-theme) THEME=0 ;;
    --no-layout) LAYOUT=0 ;;
    --replace-panels) REPLACE=1 ;;
    --wallpapers) WALL=1 ;;
    --sddm) SDDM=1 ;;
    --no-start) START=0 ;;
    -h|--help) sed -n '2,15p' "$0" | sed 's/^# \{0,1\}//'; exit 0 ;;
    *) echo "unknown option: $a" >&2; exit 2 ;;
  esac
done

c_b=$'\e[1m'; c_g=$'\e[32m'; c_y=$'\e[33m'; c_r=$'\e[31m'; c_0=$'\e[0m'
step() { echo "${c_b}==> $*${c_0}"; }
ok()   { echo "  ${c_g}ok${c_0}  $*"; }
warn() { echo "  ${c_y}!!${c_0}  $*"; WARNINGS+=("$*"); }
die()  { echo "${c_r}error:${c_0} $*" >&2; exit 1; }
WARNINGS=()
have() { command -v "$1" >/dev/null 2>&1; }

# Started from ssh/tty/an agent shell? Borrow the graphical session env from the systemd user manager,
# otherwise plasma-apply-lookandfeel / qdbus6 / kwriteconfig6 abort (rc=134) without a display.
# (never in a sandbox HOME: that must not reach the live session)
if [ -z "${WAYLAND_DISPLAY:-}" ] && [ -z "${DISPLAY:-}" ] && command -v systemctl >/dev/null 2>&1 \
   && [ "$HOME" = "$(getent passwd "$(id -u)" | cut -d: -f6)" ]; then
  while IFS='=' read -r _k _v; do
    case "$_k" in DISPLAY|WAYLAND_DISPLAY|XDG_RUNTIME_DIR|DBUS_SESSION_BUS_ADDRESS|XDG_SESSION_TYPE|XAUTHORITY)
      [ -n "${!_k:-}" ] || export "$_k=$_v" ;; esac
  done < <(systemctl --user show-environment 2>/dev/null)
fi

# Sandbox HOME (tests): systemctl/qdbus6/plasma-apply-lookandfeel talk to the LIVE session, not to $HOME.
REAL_HOME="$(getent passwd "$(id -u)" | cut -d: -f6)"
if [ "$HOME" != "$REAL_HOME" ] && [ $START = 1 ]; then
  START=0; warn "HOME=$HOME is not the real home ($REAL_HOME): live session/services will not be touched (--no-start)"
fi

BIN="$HOME/.local/bin"
UNITS="$HOME/.config/systemd/user"
APPS="$HOME/.local/share/applications"
PLASMA="$HOME/.local/share/plasma"
OPT="$HOME/.local/opt"
mkdir -p "$BIN" "$UNITS" "$APPS" "$PLASMA" "$OPT"

# ---------------------------------------------------------------- 1. preflight
step "Preflight"
have plasmashell || die "plasmashell not found: Clouva needs KDE Plasma 6"
. "$DIR/lib/preflight.sh"
[ "${CLOUVA_SKIP_PREFLIGHT:-0}" = 1 ] || preflight_checks
[ "${XDG_SESSION_TYPE:-wayland}" = "wayland" ] || warn "session is '$XDG_SESSION_TYPE'; the bar and tint daemon need Wayland"
have systemctl || die "systemd user session required"
have kpackagetool6 || die "kpackagetool6 missing (plasma-sdk / kpackage)"
have python3 || die "python3 missing"

# ---------------------------------------------------------------- 2. dependencies
step "Dependencies"
. "$DIR/lib/deps.sh"
install_deps "$DEPS"
python3 -c 'import gi, numpy, PIL' 2>/dev/null || warn "python needs gi (PyGObject), numpy and PIL"
python3 -c 'import kde_material_you_colors' 2>/dev/null || warn "python module kde_material_you_colors missing (rerun with --deps)"

QS=""
if [ -x "$OPT/quickshell/bin/quickshell" ]; then QS="$OPT/quickshell/bin/quickshell"
elif have quickshell; then QS="$(command -v quickshell)"; fi
[ -n "$QS" ] && ok "quickshell: $QS" || warn "quickshell not found: the top bar will not start"

# ---------------------------------------------------------------- 3. fonts
step "Fonts"
if ! fc-list 2>/dev/null | grep -qi "Roboto Flex"; then
  mkdir -p "$HOME/.local/share/fonts/RobotoFlex"
  cp sddm/clouva/RobotoFlex.ttf "$HOME/.local/share/fonts/RobotoFlex/"
  fc-cache -f "$HOME/.local/share/fonts" >/dev/null 2>&1 || true
  ok "Roboto Flex installed (OFL, see sddm/clouva/OFL.txt)"
else ok "Roboto Flex present"; fi

# ---------------------------------------------------------------- 4. shell: bin, plasmoids, desktoptheme
step "Shell (helpers, plasmoids, Plasma theme)"
chmod +x shell/bin/* kde/clouva-* theme/bin/* 2>/dev/null || true
for f in shell/bin/* theme/bin/* kde/clouva-kmyc kde/clouva-caffeine kde/clouva-panel-fg kde/clouva-on-change; do
  [ -f "$f" ] || continue
  case "$f" in *.qml) ;; *) ln -sf "$DIR/$f" "$BIN/$(basename "$f")" ;; esac
done
# .qml helpers must sit next to their launcher script
for f in shell/bin/*.qml; do ln -sf "$DIR/$f" "$BIN/$(basename "$f")"; done
ok "helpers linked into $BIN"
case ":$PATH:" in *":$BIN:"*) ;; *) warn "$BIN is not in PATH" ;; esac

mkdir -p "$PLASMA/desktoptheme/Clouva"
python3 shell/theme/gen_theme.py >/dev/null
cp shell/theme/metadata.json shell/theme/plasmarc "$PLASMA/desktoptheme/Clouva/"
ok "desktoptheme Clouva"
cp shell/applications/*.desktop "$APPS/"

for p in $(ls shell/plasmoids); do
  d="shell/plasmoids/$p"
  cp shell/common/*.qml "$d/contents/ui/"
  if kpackagetool6 -t Plasma/Applet -l 2>/dev/null | grep -qx "$p"; then
    kpackagetool6 -t Plasma/Applet -u "$d" >/dev/null 2>&1 && ok "plasmoid updated: $p" || warn "plasmoid update failed: $p (needs plasma-workspace/plasma-sdk)"
  else
    kpackagetool6 -t Plasma/Applet -i "$d" >/dev/null 2>&1 && ok "plasmoid installed: $p" || warn "plasmoid install failed: $p (needs plasma-workspace/plasma-sdk)"
  fi
done

# ---------------------------------------------------------------- 5. interpreter copy for the bar tint
step "Bar tint (KWin-authorised interpreter)"
"$DIR/shell/bin/clouva-heal-pix" && ok "clouva-pix + org.clouva.pix.desktop"

# ---------------------------------------------------------------- 6. theming
if [ $THEME = 1 ]; then
  step "Theme (look-and-feel, GTK, Konsole, Klassy, icons)"
  for lnf in lookandfeel/*; do
    n="$(basename "$lnf")"; rm -rf "$PLASMA/look-and-feel/$n"; mkdir -p "$PLASMA/look-and-feel"
    cp -r "$lnf" "$PLASMA/look-and-feel/$n"
  done
  ok "look-and-feel org.clouva.material.{light,dark}"

  bash theme/install.sh --quiet >/dev/null 2>&1 && ok "GTK layer (Clouva)" || warn "GTK layer failed (is adw-gtk-theme installed?)"

  mkdir -p "$HOME/.local/share/konsole"
  cp theme/konsole/Clouva.profile "$HOME/.local/share/konsole/Clouva.profile"
  kwriteconfig6 --file konsolerc --group "Desktop Entry" --key DefaultProfile Clouva.profile
  kwriteconfig6 --file konsolerc --group KonsoleWindow --key EnableSecuritySensitiveDBusAPI true
  ok "Konsole profile Clouva (live recolor enabled)"

  if [ -d "$HOME/.local/share/icons/Tela-circle" ] || [ -d /usr/share/icons/Tela-circle ]; then ok "icons: Tela-circle present"
  else bash kde/icons-tela.sh >/dev/null 2>&1 && ok "icons: Tela-circle built" || warn "Tela-circle icons missing (install tela-circle-icon-theme-all)"; fi

  # patched Klassy (Material 3 tabs etc.) built user-level, loaded via QT_PLUGIN_PATH
  . "$DIR/lib/klassy.sh"
  build_klassy || true
  write_klassy_env || true
  # Qt5 apps (AppImageLauncher, ...) cannot load Klassy: give them a qt5ct palette generated from kdeglobals
  python3 theme/bin/clouva-qt5-sync --quiet && ok "Qt5 apps themed (qt5ct)" || warn "clouva-qt5-sync failed"
  KROOT="$(klassy_plugin_root)"
  [ -n "$KROOT" ] && export QT_PLUGIN_PATH="$KROOT${QT_PLUGIN_PATH:+:$QT_PLUGIN_PATH}"
  if have klassy-settings || [ -n "$KROOT" ]; then
    have klassy-settings || export PATH="$OPT/klassy/bin:$PATH"
    QT_QPA_PLATFORM=offscreen klassy-settings -i "$DIR/kde/Clouva.klpw" >/dev/null 2>&1 && QT_QPA_PLATFORM=offscreen klassy-settings -w Clouva >/dev/null 2>&1 \
      && ok "Klassy preset Clouva" || warn "Klassy preset import failed"
    bash kde/apply-rounded.sh >/dev/null 2>&1 && ok "rounded style + animations" || warn "apply-rounded.sh failed"
  else
    bash kde/apply-rounded.sh --no-klassy >/dev/null 2>&1 && ok "KWin animations (no Klassy: Breeze style/buttons kept)" || warn "KWin animations failed"
    warn "Klassy not installed: Breeze window buttons + square corners kept (Arch: AUR klassy, others: https://github.com/paulmcauley/klassy)"
  fi

  # kde-material-you-colors config (backup once, keep user's [CUSTOM] tweaks out: we own this file)
  KC="$HOME/.config/kde-material-you-colors/config.conf"
  mkdir -p "$(dirname "$KC")"
  [ -f "$KC" ] && [ ! -f "$KC.bak-clouva" ] && cp "$KC" "$KC.bak-clouva"
  sed "s|@HOME@|$HOME|g" kde/kmyc-config.conf > "$KC"
  ok "kde-material-you-colors config (hook: clouva-on-change)"
fi

# ---------------------------------------------------------------- 7. self-heal + services
step "Services"
sub() { sed -e "s|@CLOUVA_DIR@|$DIR|g" -e "s|@QUICKSHELL@|${QS:-/usr/bin/quickshell}|g" "$1" > "$UNITS/$(basename "$1")"; }
for u in systemd/*.service systemd/*.path; do sub "$u"; done
# plasmashell: QML override dir (patched Qt5Compat DropShadow for the dock tooltip)
mkdir -p "$UNITS/plasma-plasmashell.service.d"
cp theme/qml-override/clouva-qml.conf "$UNITS/plasma-plasmashell.service.d/clouva-qml.conf"
# session-wide too (the lockscreen greeter is not a plasmashell child): same QML override path
mkdir -p "$HOME/.config/plasma-workspace/env"
printf '%s\n' '# Clouva: lockscreen WallpaperFader override (soft blur) + patched Qt5Compat; rebuilt by clouva-heal-qml' \
  'export QML_IMPORT_PATH="$HOME/.local/opt/clouva-qml${QML_IMPORT_PATH:+:$QML_IMPORT_PATH}"' > "$HOME/.config/plasma-workspace/env/clouva-qml.sh"
[ $START = 1 ] && systemctl --user daemon-reload
ok "units written to $UNITS"

"$DIR/shell/bin/clouva-heal" 2>&1 | sed 's/^/  /' || warn "clouva-heal reported errors"

if [ $START = 1 ]; then
  systemctl --user enable --now clouva-heal.path clouva-clip-text.service clouva-clip-image.service >/dev/null 2>&1 \
    && ok "clipboard watchers + heal path enabled" || warn "could not enable clipboard/heal units"
  systemctl --user enable --now clouva-kmyc.service >/dev/null 2>&1 && ok "clouva-kmyc enabled" || warn "clouva-kmyc not started"
  if [ -n "$QS" ]; then
    systemctl --user enable clouva-bar.service >/dev/null 2>&1
    systemctl --user restart clouva-bar.service && ok "clouva-bar started" || warn "clouva-bar failed (journalctl --user -u clouva-bar)"
  fi
fi

# ---------------------------------------------------------------- 8. layout + apply theme
if [ $LAYOUT = 1 ] && [ $START = 1 ]; then
  step "Plasma layout"
  if pgrep -x plasmashell >/dev/null; then
    js="$(sed "s|@REPLACE_PANELS@|$REPLACE|" shell/layout/clouva-layout.js)"
    if out="$(qdbus6 org.kde.plasmashell /PlasmaShell org.kde.PlasmaShell.evaluateScript "$js" 2>&1)"; then ok "layout: ${out:-done}"
    else warn "layout script failed: $out"; fi
  else warn "plasmashell not running: layout skipped"; fi
fi

if [ $THEME = 1 ] && [ $START = 1 ]; then
  step "Applying theme"
  if _laf="$(plasma-apply-lookandfeel -a org.clouva.material.light 2>&1)"; then ok "look-and-feel applied"
  else warn "plasma-apply-lookandfeel failed (no graphical session? run it from a desktop terminal): $(printf '%s' "$_laf" | tail -1)"; fi
  kwriteconfig6 --file plasmarc --group Theme --key name Clouva
  kwriteconfig6 --file kcminputrc --group Mouse --key cursorTheme Bibata-Modern-Classic 2>/dev/null || true
  systemctl --user restart plasma-plasmashell.service >/dev/null 2>&1 && ok "plasmashell restarted (QML override active)" || true
fi

# ---------------------------------------------------------------- 9. wallpapers / sddm
if [ $WALL = 1 ]; then step "Wallpapers"; bash wallpaper/build-packages.sh >/dev/null && ok "Clouva-{Sunrise,Lagoon,Meadow}"; fi
if [ $SDDM = 1 ]; then step "SDDM theme (sudo)"; sudo bash sddm/install.sh light && ok "SDDM theme clouva"; fi

echo
if [ ${#WARNINGS[@]} -gt 0 ]; then
  echo "${c_y}Finished with ${#WARNINGS[@]} warning(s):${c_0}"; printf '  - %s\n' "${WARNINGS[@]}"
else echo "${c_g}Clouva installed.${c_0}"; fi
echo "Log out and back in once so the lockscreen/QML override is picked up. Remove with ./uninstall.sh"
