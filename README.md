<p align="center">
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="assets/clouva-logo-dark.svg">
    <img src="assets/clouva-logo.svg" alt="Clouva logo" width="128" height="128">
  </picture>
</p>

<h1 align="center">Clouva</h1>

Mobile-style Material You desktop for **KDE Plasma 6 (Wayland)**: floating dock, Quickshell status
bar with quick settings / notifications / clipboard history, dynamic Material You colours that follow
the wallpaper (light ↔ dark), round Tela icons, Klassy window buttons, themed lockscreen and SDDM.

## Requirements
- KDE Plasma 6.x, Wayland session, systemd user session (tested: Plasma 6.8.3, CachyOS)
- Quickshell ≥ 0.3 (`quickshell` package or a build in `~/.local/opt/quickshell`)
- Packages (Arch names): `python-gobject python-numpy python-pillow wl-clipboard cliphist libnotify
  spectacle kdialog imagemagick networkmanager power-profiles-daemon adw-gtk-theme
  tela-circle-icon-theme-all ttf-jetbrains-mono-nerd qt6-5compat konsole` and from the AUR
  `klassy kde-material-you-colors python-materialyoucolor bibata-cursor-theme-bin`.
  `./install.sh --deps` installs the missing ones (needs sudo and an AUR helper).

## Install
```sh
git clone <this repo> ~/Desktop/clouva && cd ~/Desktop/clouva
./install.sh --deps            # first time; drop --deps if you manage packages yourself
```
Options: `--no-theme`, `--no-layout`, `--replace-panels`, `--wallpapers`, `--sddm`, `--no-start`.
Everything is user-level (`~/.local`, `~/.config`) except `--sddm`. The repository is used in place
(helpers in `~/.local/bin` are symlinks, the bar runs from `shell/qs`), so keep the clone where it is.
Log out and in once afterwards. Remove with `./uninstall.sh [--purge]`.

## Layout
| dir | what |
|---|---|
| `shell/qs` | Quickshell bar (clock, quick settings, notifications, clipboard, VPN, tint) |
| `shell/plasmoids` | `org.clouva.*` plasmoids: launcher, dock "C" button, clock, quick settings, desktop widgets |
| `shell/bin`, `shell/libexec` | helpers (`clouva-accent`, `clouva-wallpaper`, `clouva-ask`, `clouva-themefade`, self-heal scripts…) |
| `shell/layout` | Plasma panel/desktop layout script run by the installer |
| `kde` | Klassy preset, kde-material-you-colors patch + config, on-change hook |
| `theme` | GTK3/4 + Brave layer, Konsole profile, Qt5Compat DropShadow tooltip patch |
| `lookandfeel` | `org.clouva.material.{light,dark}` |
| `sddm` | login theme (installed with `--sddm`) |
| `systemd` | user units: `clouva-bar`, `clouva-kmyc`, clipboard watchers, `clouva-heal.{path,service}` |
| `wallpaper` | generator for the Clouva wallpaper packs |

## Self-healing
`clouva-heal` (run by `clouva-heal.path` whenever pacman changes packages) rebuilds everything that is
derived from system files, so upgrades do not leave stale copies: the patched `kde-material-you-colors`
(`clouva-heal-kmyc`), the lockscreen override (`-lockscreen`), the Qt5Compat override (`-qml`) and the
KWin-authorised python copy used by the bar tint (`-pix`). If an upstream file changed too much for
a patch to apply, the override is removed and stock behaviour is used, with a notification.

## Licence
GPL-3.0-or-later (see `LICENSE`). `sddm/clouva/RobotoFlex.ttf` is under the SIL OFL (`sddm/clouva/OFL.txt`).
