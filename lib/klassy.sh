# Clouva Klassy support (sourced by install.sh; needs: step ok warn have, OPT, DIR, BIN).
#
# Clouva's look (Material 3 tabs, tonal pill window buttons, rounded corners) needs Klassy with
# kde/klassy-clouva.patch applied. Distro packages (AUR `klassy`) are stock, so the installer
# builds a patched copy user-level into $OPT/klassy and loads it through QT_PLUGIN_PATH
# (~/.config/plasma-workspace/env/clouva-klassy.sh). Nothing under /usr is touched.
#
#   KLASSY_VERSION   upstream tag the patch was made for (default v6.7.3)
#   CLOUVA_KLASSY=0  skip the patched build (stock klassy / Breeze is used)

KLASSY_VERSION="${KLASSY_VERSION:-v6.7.3}"
KLASSY_REPO="https://github.com/paulmcauley/klassy.git"

_kl_install() {  # install only what is missing (no sudo prompt when everything is already there)
  local miss=() x; for x in "$@"; do _pm_has "$x" || miss+=("$x"); done
  [ ${#miss[@]} -eq 0 ] && return 0
  _pm_install "${miss[@]}"
}

klassy_build_deps() {
  case "$DISTRO" in
    arch) _kl_install cmake ninja extra-cmake-modules kdecoration kconfig kcoreaddons kguiaddons ki18n kwindowsystem \
            kcmutils kcolorscheme kiconthemes kirigami frameworkintegration qt6-base qt6-declarative qt6-svg gcc clang ;;
    fedora) _kl_install cmake ninja-build extra-cmake-modules gcc-c++ kdecoration-devel kf6-kconfig-devel kf6-kcoreaddons-devel \
            kf6-kguiaddons-devel kf6-ki18n-devel kf6-kwindowsystem-devel kf6-kcmutils-devel kf6-kcolorscheme-devel \
            kf6-kiconthemes-devel kf6-kirigami-devel kf6-frameworkintegration-devel qt6-qtbase-devel qt6-qtdeclarative-devel qt6-qtsvg-devel ;;
    debian) _kl_install cmake ninja-build extra-cmake-modules g++ libkdecorations3-dev libkf6config-dev libkf6coreaddons-dev \
            libkf6guiaddons-dev libkf6i18n-dev libkf6windowsystem-dev libkf6kcmutils-dev libkf6colorscheme-dev \
            libkf6iconthemes-dev libkirigami-dev libkf6style-dev libkf6frameworkintegration-dev qt6-base-dev qt6-declarative-dev libqt6svg6-dev ;;
  esac
}

klassy_patched_present() { [ -n "$(klassy_plugin_root)" ] && [ -f "$OPT/klassy/.clouva-patch-$(klassy_patch_id)" ]; }
klassy_patch_id() { sha256sum "$DIR/kde/klassy-clouva.patch" | cut -c1-12; }

build_klassy() {  # user-level patched build
  [ "${CLOUVA_KLASSY:-1}" = 0 ] && { warn "CLOUVA_KLASSY=0: skipping patched Klassy"; return 0; }
  klassy_patched_present && { ok "patched Klassy present ($OPT/klassy)"; return 0; }
  step "Building patched Klassy $KLASSY_VERSION (several minutes)"
  klassy_build_deps || warn "some Klassy build dependencies failed to install"
  local src="${XDG_CACHE_HOME:-$HOME/.cache}/clouva/klassy"
  rm -rf "$src"; mkdir -p "$(dirname "$src")"
  git clone -q --depth 1 --branch "$KLASSY_VERSION" "$KLASSY_REPO" "$src" || { warn "klassy clone failed"; return 1; }
  ( cd "$src" && git apply "$DIR/kde/klassy-clouva.patch" ) || { warn "klassy patch does not apply to $KLASSY_VERSION"; return 1; }
  # CMake can lag behind a brand-new GCC ("No known features for CXX compiler"): retry the configure with clang.
  _kl_cfg() { cmake -GNinja -S . -B build -DCMAKE_BUILD_TYPE=Release -DCMAKE_INSTALL_PREFIX="$OPT/klassy" \
         -DBUILD_TESTING=OFF -DBUILD_QT5=OFF -DKDE_INSTALL_USE_QT_SYS_PATHS=OFF "$@" >"$src/cmake.log" 2>&1; }
  ( cd "$src" \
    && { _kl_cfg || { command -v clang++ >/dev/null && rm -rf build && _kl_cfg -DCMAKE_C_COMPILER=clang -DCMAKE_CXX_COMPILER=clang++; }; } \
    && cmake --build build -j"$(nproc)" >"$src/build.log" 2>&1 \
    && cmake --install build >"$src/install.log" 2>&1 ) \
    || { warn "klassy build failed (see $src/*.log)"; return 1; }
  rm -f "$OPT"/klassy/.clouva-patch-*; : > "$OPT/klassy/.clouva-patch-$(klassy_patch_id)"
  ok "patched Klassy built into $OPT/klassy"
}

# Locate the plugin root that holds styles/klassy6.so (layout differs per CMake prefix/libdir).
klassy_plugin_root() {
  local d
  for d in "$OPT/klassy/lib/plugins" "$OPT/klassy/lib64/plugins" "$OPT/klassy/lib/qt6/plugins" "$OPT/klassy/lib64/qt6/plugins"; do
    [ -f "$d/styles/klassy6.so" ] && { echo "$d"; return 0; }
  done
  local so; so="$(find "$OPT/klassy" -path '*styles/klassy6.so' 2>/dev/null | head -1)"
  [ -n "$so" ] && dirname "$(dirname "$so")"
}

# Env so every Qt app of the session loads the patched style + KWin the patched decoration.
write_klassy_env() {
  local root; root="$(klassy_plugin_root)"
  [ -z "$root" ] && return 1
  mkdir -p "$HOME/.config/plasma-workspace/env"
  printf '%s\n' "# Clouva: patched Klassy style (Material 3 tabs, Dolphin selection text); see lib/klassy.sh" \
    "export QT_PLUGIN_PATH=\"$root\${QT_PLUGIN_PATH:+:\$QT_PLUGIN_PATH}\"" \
    > "$HOME/.config/plasma-workspace/env/clouva-klassy.sh"
  ok "env: clouva-klassy.sh (QT_PLUGIN_PATH=$root)"
}
