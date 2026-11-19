# Clouva app theme layer (GTK3 / GTK4 / libadwaita / Konsole / Brave)

Material 3 Expressive (phone-style desktop) look for apps, colors from the live
`kde-material-you-colors` palette. The Qt widget style, KWin, and breezerc belong to the shell task, not this layer.

## Base
- **adw-gtk3 v6.5** (`adw-gtk-theme` in Arch `extra`). It's maintained and makes GTK3 match libadwaita.
  It currently lives as a user copy in `~/.local/share/themes/adw-gtk3{,-dark}` (no sudo).
  Preferred: `sudo pacman -S adw-gtk-theme`, then `gio trash ~/.local/share/themes/adw-gtk3 ~/.local/share/themes/adw-gtk3-dark`
  and re-run `./install.sh` (the base path is detected automatically, `/usr/share` first).
- libadwaita apps ignore `gtk-theme-name`, so the same layer is also imported from `~/.config/gtk-4.0/gtk.css`.

## Shape scale
window 16 · menus/popovers 16 · buttons pill (press → 12, M3E shape morph) · inputs 12 (search = pill)
· cards/boxed lists 24 (rows are segmented tiles, 6px inner corners) · dialogs 28.
Surfaces are opaque tonal containers (no transparency), so contrast doesn't depend on the wallpaper.

## Files
| repo | installed to |
|---|---|
| `index.theme`, `gtk-3.0/*.css`, `gtk-4.0/*.css` | `~/.local/share/themes/Clouva/` |
| `bin/clouva-gtk-sync` | `~/.local/bin/` – palette → `clouva-colors*.css`, live reload |
| `bin/clouva-brave-gtk` | `~/.local/bin/` – Brave → GTK theme + follow system (run with Brave closed) |
| `../kde/clouva-on-change` | `~/.local/bin/` – kde-material-you-colors `on_change_hook`, chains the sync |
| `konsole/Clouva.profile` | `~/.local/share/konsole/` (default profile; ColorScheme MaterialYou) |
| `tools/` | verification demos + `shot.sh` |

Generated (not in git): `clouva-colors-{light,dark}.css` (GTK3), `clouva-colors.css` (GTK4, light + `@media dark`), `base*.css`.

## Flow
wallpaper/mode change → kde-material-you-colors → `clouva-on-change` → `clouva-gtk-sync`
→ rewrites colors → bounces the GTK theme through kded gtkconfig (`adw-gtk3` → `Clouva`) so running apps reload.
Light/dark: kde-gtk-config sets `gtk-application-prefer-dark-theme` / portal `color-scheme` from the Plasma scheme.

## Install / update
`./install.sh` (idempotent; add `--reload` to force a live reload).

## Rollback
```sh
qdbus6 org.kde.kded6 /modules/gtkconfig org.kde.GtkConfig.setGtkTheme Breeze
cp ~/.config/gtk-4.0/gtk.css.bak-clouva ~/.config/gtk-4.0/gtk.css
cp ~/.config/konsolerc.bak-clouva ~/.config/konsolerc
# Brave (closed): cp "<profile>/Preferences.bak-clouva" "<profile>/Preferences"
gio trash ~/.local/share/themes/Clouva ~/.local/bin/clouva-gtk-sync ~/.local/bin/clouva-brave-gtk
```
