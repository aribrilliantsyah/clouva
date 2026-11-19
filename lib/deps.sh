# Clouva dependency installer (sourced by install.sh; needs: step ok warn have, OPT, DIR).
# Supports Arch-based (pacman + AUR), Fedora-based (dnf), Debian/Ubuntu-based (apt).
# Anything the distro repos lack is fetched user-level (~/.local) from upstream releases.

detect_distro() {
  local id="" like=""
  [ -r /etc/os-release ] && . /etc/os-release && { id="${ID:-}"; like="${ID_LIKE:-}"; }
  case " $id $like " in
    *" arch "*|*" cachyos "*|*" manjaro "*|*" endeavouros "*) DISTRO=arch ;;
    *" fedora "*|*" rhel "*|*" nobara "*) DISTRO=fedora ;;
    *" debian "*|*" ubuntu "*) DISTRO=debian ;;
    *) DISTRO=unknown ;;
  esac
  DISTRO_NAME="${PRETTY_NAME:-$id}"
}

SUDO=""; [ "$(id -u)" -ne 0 ] && have sudo && SUDO=sudo

# ---- package lists (distro names)
PKG_ARCH=(python python-gobject python-numpy python-pillow python-pyqt6 python-pip qt6-5compat qt6-declarative qt6-tools
  wl-clipboard cliphist libnotify spectacle kdialog imagemagick networkmanager power-profiles-daemon
  xdg-utils curl git patch unzip fontconfig gtk-update-icon-cache adw-gtk-theme tela-circle-icon-theme-all
  ttf-jetbrains-mono-nerd konsole quickshell qt5ct breeze5)
AUR_ARCH=(kde-material-you-colors python-materialyoucolor bibata-cursor-theme-bin)

PKG_FEDORA=(python3 python3-gobject python3-numpy python3-pillow python3-pyqt6 python3-pip python3-devel gcc
  qt6-qt5compat qt6-qtdeclarative qt6-qttools wl-clipboard cliphist libnotify spectacle kdialog ImageMagick
  NetworkManager power-profiles-daemon xdg-utils curl git patch unzip xz fontconfig python3-dbus python3-magic gtk-update-icon-cache
  adw-gtk3-theme konsole quickshell qt5ct breeze-qt5 kf6-kpackage plasma-sdk dbus-devel glib2-devel)

PKG_DEBIAN=(python3 python3-gi python3-numpy python3-pil python3-pyqt6 python3-pip python3-dev gcc
  qml6-module-qt5compat-graphicaleffects qml6-module-qtquick qml6-module-qtquick-controls
  qml6-module-qtquick-layouts qml6-module-qtquick-window qml6-module-qtquick-templates
  qdbus-qt6 wl-clipboard cliphist libnotify-bin kde-spectacle kdialog imagemagick network-manager
  power-profiles-daemon xdg-utils curl git patch unzip xz-utils fontconfig python3-dbus python3-magic libgtk-3-bin libgtk-4-bin konsole
  kpackagetool6 plasma-sdk libdbus-1-dev libglib2.0-dev)

_pm_has() {  # is package installed?
  case "$DISTRO" in
    arch) pacman -Qq "$1" >/dev/null 2>&1 ;;
    fedora) rpm -q "$1" >/dev/null 2>&1 ;;
    debian) dpkg -s "$1" >/dev/null 2>&1 ;;
  esac
}
_pm_avail() { # is package available in repos?
  case "$DISTRO" in
    arch) pacman -Si "$1" >/dev/null 2>&1 ;;
    fedora) dnf -q repoquery "$1" 2>/dev/null | grep -q . ;;
    debian) apt-cache show "$1" >/dev/null 2>&1 ;;
  esac
}
_pm_install() {
  case "$DISTRO" in
    arch) $SUDO pacman -S --needed --noconfirm "$@" ;;
    fedora) $SUDO dnf install -y --setopt=install_weak_deps=False "$@" ;;
    debian) $SUDO env DEBIAN_FRONTEND=noninteractive apt-get install -y --no-install-recommends "$@" ;;
  esac
}

_ghdl() { # _ghdl owner/repo regex dest-file  -> download latest release asset matching regex
  local url
  url="$(curl -fsSL "https://api.github.com/repos/$1/releases/latest" 2>/dev/null \
        | grep -o '"browser_download_url": *"[^"]*"' | cut -d'"' -f4 | grep -E "$2" | head -1)"
  [ -n "$url" ] || return 1
  curl -fsSL -o "$3" "$url"
}

fb_nerdfont() {
  fc-list 2>/dev/null | grep -qi "JetBrainsMono.*Nerd\|JetBrainsMono NF" && return 0
  local d="$HOME/.local/share/fonts/JetBrainsMonoNerd" z; z="$(mktemp)"
  mkdir -p "$d"
  if curl -fsSL -o "$z" https://github.com/ryanoasis/nerd-fonts/releases/latest/download/JetBrainsMono.zip \
     && unzip -oq "$z" '*.ttf' -d "$d"; then fc-cache -f "$d" >/dev/null 2>&1; rm -f "$z"; ok "JetBrainsMono Nerd Font (user fonts)"
  else rm -f "$z"; warn "could not fetch JetBrainsMono Nerd Font"; fi
}
fb_adwgtk() {
  [ -d /usr/share/themes/adw-gtk3 ] || [ -d "$HOME/.local/share/themes/adw-gtk3" ] && return 0
  local z; z="$(mktemp --suffix=.tar.xz)"
  if _ghdl lassekongo83/adw-gtk3 '\.tar\.xz$' "$z"; then
    mkdir -p "$HOME/.local/share/themes" && tar -xf "$z" -C "$HOME/.local/share/themes" && ok "adw-gtk3 (user themes)"
  else warn "could not fetch adw-gtk3"; fi; rm -f "$z"
}
fb_bibata() {
  [ -d /usr/share/icons/Bibata-Modern-Classic ] || [ -d "$HOME/.local/share/icons/Bibata-Modern-Classic" ] && return 0
  local z; z="$(mktemp --suffix=.tar.xz)"
  if _ghdl ful1e5/Bibata_Cursor 'Bibata-Modern-Classic\.tar\.xz$' "$z"; then
    mkdir -p "$HOME/.local/share/icons" && tar -xf "$z" -C "$HOME/.local/share/icons" && ok "Bibata cursor (user icons)"
  else warn "could not fetch Bibata cursor"; fi; rm -f "$z"
}
fb_kmyc() {  # kde-material-you-colors from PyPI, user-level
  python3 -c 'import kde_material_you_colors' 2>/dev/null && return 0
  # PyGObject / dbus-python / numpy / pillow come from distro packages (building them needs cairo etc.),
  # so install only kmyc + materialyoucolor + pywal from PyPI, without dependency resolution.
  local pip=(python3 -m pip install --user --quiet --no-deps) ex=""
  python3 -m pip install --help 2>/dev/null | grep -q break-system-packages && ex="--break-system-packages"
  # pinned: kde/kmyc-patch/clouva.patch is made for 2.2.0 (2.3.0 changed plasma_utils.py; the heal script falls back to stock)
  "${pip[@]}" $ex "kde-material-you-colors==${KMYC_VERSION:-2.2.0}" materialyoucolor pywal16 \
    && ok "kde-material-you-colors (pip --user, no-deps)" || warn "pip install kde-material-you-colors failed"
}

build_quickshell() {  # user-level source build (Debian/Ubuntu have no package)
  local src="${XDG_CACHE_HOME:-$HOME/.cache}/clouva/quickshell"
  step "Building Quickshell from source (several minutes)"
  _pm_install cmake ninja-build pkg-config qt6-base-dev qt6-declarative-dev qt6-declarative-private-dev \
    qt6-wayland-dev qt6-wayland-private-dev qt6-shadertools-dev spirv-tools libwayland-dev wayland-protocols \
    libxcb1-dev libdrm-dev libgbm-dev libpipewire-0.3-dev libpam0g-dev libpolkit-agent-1-dev libpolkit-gobject-1-dev \
    libcli11-dev libjemalloc-dev libegl-dev libgl-dev libxkbcommon-dev g++ || warn "some Quickshell build dependencies failed to install"
  [ -d "$src" ] || git clone -q --depth 1 https://git.outfoxxed.me/quickshell/quickshell.git "$src" || { warn "quickshell clone failed"; return 1; }
  ( cd "$src" && cmake -GNinja -B build -DCMAKE_BUILD_TYPE=Release -DCMAKE_INSTALL_PREFIX="$OPT/quickshell" \
      -DDISTRIBUTOR="Clouva user build" -DCRASH_HANDLER=OFF >/dev/null && cmake --build build >/dev/null && cmake --install build >/dev/null ) \
    && ok "quickshell built into $OPT/quickshell" || warn "quickshell build failed (see $src)"
}

# install_deps <install:0|1>
install_deps() {
  local doinst="$1" missing=() p list
  detect_distro
  ok "distro: $DISTRO_NAME ($DISTRO)"
  case "$DISTRO" in
    arch) list=("${PKG_ARCH[@]}") ;; fedora) list=("${PKG_FEDORA[@]}") ;; debian) list=("${PKG_DEBIAN[@]}") ;;
    *) warn "unsupported distro: install equivalents of ${PKG_ARCH[*]} manually"; return 0 ;;
  esac
  [ "$DISTRO" = debian ] && [ "$doinst" = 1 ] && $SUDO apt-get update -qq >/dev/null 2>&1
  [ "$DISTRO" = fedora ] && [ "$doinst" = 1 ] && $SUDO dnf install -y -q --setopt=install_weak_deps=False dnf-plugins-core >/dev/null 2>&1
  for p in "${list[@]}"; do _pm_has "$p" || missing+=("$p"); done
  # quickshell may already be a user build
  if [ -x "$OPT/quickshell/bin/quickshell" ] || have quickshell; then
    local _m=(); for p in ${missing[@]+"${missing[@]}"}; do [ "$p" = quickshell ] || _m+=("$p"); done
    missing=(${_m[@]+"${_m[@]}"})
  fi
  if [ ${#missing[@]} -eq 0 ]; then ok "repo packages complete"
  elif [ "$doinst" = 1 ]; then
    local avail=() gone=()
    for p in "${missing[@]}"; do _pm_avail "$p" && avail+=("$p") || gone+=("$p"); done
    [ ${#gone[@]} -gt 0 ] && echo "  not in repos (fallback below): ${gone[*]}"
    if [ ${#avail[@]} -gt 0 ]; then
      echo "  installing: ${avail[*]}"
      _pm_install "${avail[@]}" >/dev/null 2>"${TMPDIR:-/tmp}/clouva-deps.err" && ok "repo packages installed" \
        || { warn "package install failed: $(tail -2 "${TMPDIR:-/tmp}/clouva-deps.err" | tr '\n' ' ')"; }
    fi
  else
    warn "missing packages: ${missing[*]}   (rerun with --deps)"
  fi

  if [ "$DISTRO" = arch ]; then
    local ma=(); for p in "${AUR_ARCH[@]}"; do _pm_has "$p" || ma+=("$p"); done
    if [ ${#ma[@]} -gt 0 ]; then
      if [ "$doinst" = 1 ]; then
        local h=""; have paru && h=paru; [ -z "$h" ] && have yay && h=yay
        if [ -n "$h" ]; then "$h" -S --needed --noconfirm "${ma[@]}" >/dev/null 2>&1 && ok "AUR: ${ma[*]}" || warn "AUR install failed: ${ma[*]}"
        else
          warn "no AUR helper; using fallbacks where possible "
          fb_kmyc; fb_bibata
        fi
      else warn "missing AUR packages: ${ma[*]}   (rerun with --deps)"; fi
    fi
  elif [ "$doinst" = 1 ]; then
    fb_nerdfont; fb_adwgtk; fb_bibata; fb_kmyc
    if ! { [ -x "$OPT/quickshell/bin/quickshell" ] || have quickshell; }; then
      if [ "$DISTRO" = debian ]; then build_quickshell; else warn "quickshell missing (not in repos): see https://quickshell.org"; fi
    fi
  fi
}
