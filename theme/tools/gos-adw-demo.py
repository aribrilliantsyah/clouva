#!/usr/bin/env python3
"""libadwaita test window shaped like the Clouva Settings app (gb-ref2) — for theme verification."""
import sys, gi
gi.require_version("Gtk", "4.0"); gi.require_version("Adw", "1")
from gi.repository import Gtk, Adw

SECTIONS = [("Clouva services", "Sign in to your Clouva account"),
            ("Device & accessories", "Touchpad, keyboard, display, sound"),
            ("Network & internet", "Wi-Fi, hotspot"),
            ("Connected devices", "Bluetooth, pairing"),
            ("Apps", "Assistant, recent apps, default apps")]

def on_activate(app):
    win = Adw.ApplicationWindow(application=app, title="Settings", default_width=1000, default_height=760)
    split = Adw.NavigationSplitView(min_sidebar_width=300)
    # sidebar
    sb_view = Adw.ToolbarView(); sb_head = Adw.HeaderBar(show_title=False); sb_view.add_top_bar(sb_head)
    sbox = Gtk.Box(orientation=Gtk.Orientation.VERTICAL, spacing=12, margin_start=12, margin_end=12, margin_top=6)
    search = Gtk.SearchEntry(placeholder_text="Search settings"); sbox.append(search)
    lst = Gtk.ListBox(css_classes=["navigation-sidebar"])
    for t, s in SECTIONS:
        r = Adw.ActionRow(title=t, subtitle=s, use_markup=False); lst.append(r)
    lst.select_row(lst.get_row_at_index(2)); sbox.append(lst)
    sb_view.set_content(sbox)
    split.set_sidebar(Adw.NavigationPage(title="Settings", child=sb_view))
    # content
    page = Adw.PreferencesPage()
    g1 = Adw.PreferencesGroup(title="Network &amp; internet")
    r = Adw.ActionRow(title="Internet", subtitle="Networks available"); r.add_prefix(Gtk.Image(icon_name="network-wireless-symbolic")); r.set_activatable(True); g1.add(r)
    sw = Adw.SwitchRow(title="Airplane mode"); g1.add(sw)
    sw2 = Adw.SwitchRow(use_markup=False, title="Hotspot & tethering", subtitle="Off", active=True); g1.add(sw2)
    g1.add(Adw.ComboRow(title="Data Saver", model=Gtk.StringList.new(["Off", "On", "Automatic"])))
    g1.add(Adw.EntryRow(title="Private DNS"))
    page.add(g1)
    g2 = Adw.PreferencesGroup(title="Display")
    box = Gtk.Box(spacing=12, margin_top=8, margin_bottom=8)
    sc = Gtk.Scale.new_with_range(Gtk.Orientation.HORIZONTAL, 0, 100, 1); sc.set_value(62); sc.set_hexpand(True)
    box.append(Gtk.Image(icon_name="display-brightness-symbolic")); box.append(sc)
    g2.add(box)
    btns = Gtk.Box(spacing=8, halign=Gtk.Align.END, margin_top=12)
    btns.append(Gtk.Button(label="Cancel"))
    btns.append(Gtk.Button(label="Apply", css_classes=["suggested-action"]))
    btns.append(Gtk.Button(label="Forget", css_classes=["destructive-action"]))
    g2.add(btns)
    tg = Gtk.Box(css_classes=["linked"], halign=Gtk.Align.START, margin_top=12)
    for i, l in enumerate(["Light", "Dark", "Auto"]):
        b = Gtk.ToggleButton(label=l, active=(i == 2)); tg.append(b)
    g2.add(tg)
    pb = Gtk.ProgressBar(fraction=0.4, margin_top=16); g2.add(pb)
    page.add(g2)
    cv = Adw.ToolbarView(); ch = Adw.HeaderBar(); ch.pack_end(Gtk.MenuButton(icon_name="open-menu-symbolic", menu_model=None)); cv.add_top_bar(ch)
    cv.set_content(page)
    split.set_content(Adw.NavigationPage(title="Network & internet", child=cv))
    win.set_content(split)
    win.present()

app = Adw.Application(application_id="org.clouva.ThemeDemo")
app.connect("activate", on_activate)
app.run(sys.argv[:1])
