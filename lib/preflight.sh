# Clouva system requirement checks (sourced by install.sh; needs: ok warn die have, DEPS, START, DISTRO set later).
# Hard failures (die): not Plasma 6, no network while --deps is requested, disk nearly full.
# Soft (warn): old Plasma/Qt, low memory, no network.

# install.sh runs with set -euo pipefail and plasmashell/kwin abort without a display, so every probe here
# is wrapped: _probe <cmd...> prints the output or nothing, and never fails.
_probe() { { timeout 10 "$@" 2>/dev/null || true; } 2>/dev/null; }

_ver_ge() { [ "$(printf '%s\n%s\n' "$2" "$1" | sort -V | head -1)" = "$2" ]; }   # _ver_ge have need

preflight_checks() {
  local pv kv qv

  # --- Plasma / KWin
  pv="$(_probe plasmashell --version | awk '{print $2}')"
  # outside a graphical session (ssh, tty) plasmashell prints nothing: retry headless, then ask the package manager
  [ -n "$pv" ] || pv="$(QT_QPA_PLATFORM=offscreen _probe plasmashell --version | awk '{print $2}')"
  [ -n "$pv" ] || pv="$( (_probe pacman -Q plasma-workspace | awk '{print $2}'; \
      _probe rpm -q --qf '%{VERSION}\n' plasma-workspace; \
      _probe dpkg-query -W -f='${Version}\n' plasma-workspace) | grep -m1 -oE '^[0-9]+(\.[0-9]+)+' || true )"
  case "$pv" in 6.*) ;; *) die "Plasma 6 required (found '${pv:-none}')" ;; esac
  if _ver_ge "$pv" 6.2; then ok "Plasma $pv"
  else warn "Plasma $pv is older than 6.2: some effects/widgets may misbehave (tested on 6.8)"; fi
  if have kwin_wayland; then
    kv="$(_probe kwin_wayland --version | awk '{print $2}')"
    [ -n "$kv" ] && { _ver_ge "$kv" 6.2 && ok "KWin $kv" || warn "KWin $kv is older than 6.2 (bar tint needs ScreenShot2 + scripting)"; }
  else warn "kwin_wayland not found: Clouva needs the Wayland session of KWin"; fi

  # --- Qt 6
  qv="$( (_probe qtpaths6 --qt-version; _probe qmake6 -query QT_VERSION; _probe qtpaths --qt-version) | head -1)"
  if [ -n "$qv" ]; then
    _ver_ge "$qv" 6.6 && ok "Qt $qv" || warn "Qt $qv is older than 6.6: Quickshell needs Qt >= 6.6"
  else warn "could not detect the Qt 6 version (qtpaths6 missing)"; fi

  # --- memory (available RAM + free swap, MiB)
  local ram swap tot
  ram="$(awk '/^MemAvailable:/{print int($2/1024)}' /proc/meminfo 2>/dev/null)"
  swap="$(awk '/^SwapFree:/{print int($2/1024)}' /proc/meminfo 2>/dev/null)"
  if [ -n "$ram" ]; then
    tot=$(( ${ram:-0} + ${swap:-0} / 2 ))
    if [ "$ram" -lt 1024 ]; then warn "only ${ram} MiB RAM available (swap free ${swap:-0} MiB): the installer can be slow; close apps first"
    else ok "memory: ${ram} MiB available, swap free ${swap:-0} MiB"; fi
    # Quickshell source build on Debian/Ubuntu is the memory hog
    if [ "${DEPS:-0}" = 1 ] && [ ! -x "$OPT/quickshell/bin/quickshell" ] && ! have quickshell && [ "$tot" -lt 2500 ]; then
      warn "building Quickshell needs ~2.5 GiB (RAM + swap); only ~${tot} MiB usable: it may be killed by the OOM killer"
    fi
  fi

  # --- disk (free MiB on $HOME)
  local free need=800
  [ "${DEPS:-0}" = 1 ] && need=3000
  free="$(df -Pm "$HOME" 2>/dev/null | awk 'NR==2{print $4}')"
  if [ -n "$free" ]; then
    if [ "$free" -lt 400 ]; then die "only ${free} MiB free in \$HOME (need at least ~${need} MiB)"
    elif [ "$free" -lt "$need" ]; then warn "${free} MiB free in \$HOME, recommended >= ${need} MiB"
    else ok "disk: $(( free / 1024 )) GiB free in \$HOME"; fi
  fi

  # --- network (only matters when something must be downloaded)
  if timeout 10 curl -fsI --max-time 6 https://github.com >/dev/null 2>&1 || timeout 10 curl -fsI --max-time 6 https://pypi.org >/dev/null 2>&1; then
    ok "network: reachable"
  elif [ "${DEPS:-0}" = 1 ]; then
    die "no internet connection but --deps needs to download packages"
  else
    warn "no internet connection: font/theme/icon fallbacks that are missing cannot be fetched"
  fi
}
