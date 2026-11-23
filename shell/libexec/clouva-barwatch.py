#!/usr/bin/env python3
# Mobile-style status bar tint helper for the Quickshell bar.
# A KWin script reports the topmost window that touches the top work-area edge; this daemon
# samples that window's titlebar colour (KWin ScreenShot2, needs the authorised interpreter copy
# ~/.local/opt/clouva/clouva-pix, see org.clouva.pix.desktop) and prints one line per change:
#   "<#rrggbb>"  window touches the bar   |   "none"  nothing touches it
import json, os, subprocess, sys, tempfile
import gi
from gi.repository import Gio, GLib

NAME, PATH, IFACE = "org.clouva.BarWatch", "/org/clouva/BarWatch", "org.clouva.BarWatch"
bus = Gio.bus_get_sync(Gio.BusType.SESSION)

KWIN_JS = r'''
var NAME = "clouva-barwatch";
function top() {
  var so = workspace.stackingOrder;
  for (var i = so.length - 1; i >= 0; i--) {
    var w = so[i];
    if (w.resourceClass == "quickshell" || w.resourceClass == "plasmashell" || w.resourceClass == "krunner") continue;
    if (!w.normalWindow || w.minimized || w.deleted || !w.visible && w.visible !== undefined) continue;
    if (w.desktops && w.desktops.length && w.desktops.indexOf(workspace.currentDesktop) < 0) continue;
    var a = workspace.clientArea(KWin.MaximizeArea, w);
    var g = w.frameGeometry;
    if (g.width < a.width * 0.9) continue;
    if (g.y <= a.y + 2 && g.y + g.height > a.y + 40) return {x: Math.round(g.x), y: Math.round(Math.max(g.y, a.y)), w: Math.round(g.width), a: w.active};
    return null;           // topmost large window does not reach the bar: nothing touches it
  }
  return null;
}
var timer = new QTimer ? null : null;
function dbg() {
  var so = workspace.stackingOrder, out = [];
  for (var i = so.length - 1; i >= 0 && i > so.length - 5; i--) { var w = so[i], a = workspace.clientArea(KWin.MaximizeArea, w), g = w.frameGeometry;
    out.push(w.resourceClass + " n=" + w.normalWindow + " min=" + w.minimized + " g=" + [g.x, g.y, g.width, g.height] + " a=" + [a.x, a.y, a.width, a.height]); }
  return out.join(" | ");
}
function send() {
  var t = top();
  if (t) t.dbg = dbg(); else t = {dbg: dbg()};
  callDBus("org.clouva.BarWatch", "/org/clouva/BarWatch", "org.clouva.BarWatch", "Update", JSON.stringify(t));
}
function hook(w) {
  if (!w.normalWindow) return;
  w.frameGeometryChanged.connect(send); w.minimizedChanged.connect(send); w.activeChanged.connect(send);
  w.desktopsChanged.connect(send);
}
workspace.windowAdded.connect(function(w) { hook(w); send(); });
workspace.windowRemoved.connect(send);
workspace.windowActivated.connect(send);
workspace.currentDesktopChanged.connect(send);
workspace.stackingOrderChanged && workspace.stackingOrderChanged.connect(send);
workspace.windowList().forEach(hook);
send();
'''.replace("var timer = new QTimer ? null : null;\n", "")

last = [None]
pending = [0]

def emit(s):
    if s != last[0]:
        last[0] = s
        sys.stdout.write(s + "\n"); sys.stdout.flush()

# KWin ScreenShot2 replies with a QImage::Format id: 16-18 are RGBA byte order (Plasma 6.8+),
# 4-6 are BGRA (ARGB32 little-endian, Plasma <= 6.7). Reading the wrong one swaps red and blue.
def is_rgba(res):
    try: return int(res[0].unpack()[0].get("format", 6)) in (16, 17, 18)
    except Exception: return False
capture_rgba_default = False

def sample(x, y, w):
    r, wr = os.pipe()
    H = 2
    try:
        res = bus.call_with_unix_fd_list_sync(
            "org.kde.KWin", "/org/kde/KWin/ScreenShot2", "org.kde.KWin.ScreenShot2", "CaptureArea",
            GLib.Variant("(iiuua{sv}h)", (x, y + 2, w, H, {"native-resolution": GLib.Variant("b", True)}, 0)),
            None, Gio.DBusCallFlags.NONE, 3000, Gio.UnixFDList.new_from_array([wr]), None)
        rgba = is_rgba(res)
        need = w * H * 4
        buf = b""
        while len(buf) < need:
            c = os.read(r, need - len(buf))
            if not c: break
            buf += c
        if len(buf) < need: return None
        hist = {}
        for i in range(0, w * 4, 16):
            if rgba: rr, g, b = buf[i], buf[i + 1], buf[i + 2]
            else: b, g, rr = buf[i], buf[i + 1], buf[i + 2]
            k = (rr >> 4, g >> 4, b >> 4)
            e = hist.get(k)
            if e: e[0] += 1; e[1] += rr; e[2] += g; e[3] += b
            else: hist[k] = [1, rr, g, b]
        n, sr, sg, sb = max(hist.values(), key=lambda v: v[0])
        return "#%02x%02x%02x" % (sr // n, sg // n, sb // n)
    except Exception:
        return None
    finally:
        os.close(r)

def capture(x, y, w, h):
    r, wr = os.pipe()
    try:
        res = bus.call_with_unix_fd_list_sync(
            "org.kde.KWin", "/org/kde/KWin/ScreenShot2", "org.kde.KWin.ScreenShot2", "CaptureArea",
            GLib.Variant("(iiuua{sv}h)", (x, y, w, h, {"native-resolution": GLib.Variant("b", True)}, 0)),
            None, Gio.DBusCallFlags.NONE, 3000, Gio.UnixFDList.new_from_array([wr]), None)
        capture.rgba = is_rgba(res)
        need = w * h * 4
        buf = bytearray()
        while len(buf) < need:
            c = os.read(r, need - len(buf))
            if not c: break
            buf += c
        return bytes(buf) if len(buf) >= need else None
    except Exception:
        return None
    finally:
        os.close(r)

capture.rgba = False

def sample_wall(width):
    """Median colour of the bar strip (wallpaper; bar text is a small minority so the median ignores it)."""
    H = 36
    buf = capture(0, 0, width, H)
    if not buf: return None
    px = []
    for row in range(0, H, 6):
        base = row * width * 4
        for i in range(base, base + width * 4, 24):
            px.append((buf[i], buf[i + 1], buf[i + 2]) if capture.rgba else (buf[i + 2], buf[i + 1], buf[i]))
    if not px: return None
    px.sort(key=lambda c: 0.299 * c[0] + 0.587 * c[1] + 0.114 * c[2])
    r, g, b = px[len(px) // 2]
    return "w#%02x%02x%02x" % (r & 0xf8, g & 0xf8, b & 0xf8)

SCREEN_W = [1920]
state = {"t": None}

def tick():
    t = state["t"]
    if t:
        c = sample(max(0, t["x"]), t["y"], t["w"])
        if c: emit(c)
    else:
        tick.n = getattr(tick, "n", 0) + 1
        if tick.n % 4 == 0: wall()
    return True

def wall():
    w = sample_wall(SCREEN_W[0])
    if w and w != wall.last:
        wall.last = w
        sys.stdout.write(w + "\n"); sys.stdout.flush()
wall.last = None

def do_sample():
    pending[0] = 0
    t = state["t"]
    if not t:
        emit("none"); wall(); return False
    c = sample(max(0, t["x"]), t["y"], t["w"])
    emit(c or "none")
    return False

got = [False]
def on_update(arg):
    got[0] = True
    try: t = json.loads(arg)
    except Exception: t = None
    if t and t.get("dbg") and os.environ.get("BW_DEBUG"): sys.stderr.write(t["dbg"] + "\n")
    if t and "x" not in t: t = None
    state["t"] = t
    if not t:
        emit("none"); GLib.timeout_add(150, lambda: (wall(), False)[1]); return
    if pending[0]: GLib.source_remove(pending[0])
    pending[0] = GLib.timeout_add(50, do_sample)   # let KWin finish its resize/activation repaint

XML = '<node><interface name="%s"><method name="Update"><arg type="s" direction="in"/></method></interface></node>' % IFACE

def call(conn, sender, path, iface, method, params, inv):
    if method == "Update": on_update(params.unpack()[0])
    inv.return_value(None)

def acquired(conn, name):
    node = Gio.DBusNodeInfo.new_for_xml(XML)
    conn.register_object(PATH, node.interfaces[0], call, None, None)
    # KWin dropped the first send() when the script was loaded right at name acquisition
    GLib.timeout_add(800, lambda: (load_script(), False)[1])
    # KWin sometimes accepts the script but its first send() never arrives (race with name ownership):
    # until an Update shows up, reload the script every 2s (max 8 tries)
    tries = [0]
    def watchdog():
        if got[0] or tries[0] >= 8: return False
        tries[0] += 1; load_script(); return True
    GLib.timeout_add(2800, watchdog)

# KWin keeps a script registered under its plugin name even after the daemon died; reloading the same
# name then silently produces no updates (bar never tints). So: unload the legacy name, and use a
# per-process name that is always fresh.
SCRIPT_NAME = "clouva-barwatch-%d" % os.getpid()

def unload(name):
    try:
        bus.call_sync("org.kde.KWin", "/Scripting", "org.kde.kwin.Scripting", "unloadScript",
                      GLib.Variant("(s)", (name,)), None, Gio.DBusCallFlags.NONE, 2000, None)
    except Exception: pass

def load_script():
    path = os.path.join(tempfile.gettempdir(), "clouva-barwatch-%d.js" % os.getpid())
    open(path, "w").write(KWIN_JS)
    unload("clouva-barwatch"); unload(SCRIPT_NAME)
    try:
        r = bus.call_sync("org.kde.KWin", "/Scripting", "org.kde.kwin.Scripting", "loadScript",
                          GLib.Variant("(ss)", (path, SCRIPT_NAME)), None, Gio.DBusCallFlags.NONE, 3000, None)
        sid = r.unpack()[0]
        if sid < 0: raise RuntimeError("loadScript returned %d" % sid)
        # Script<id>.run is unreliable on Plasma 6.8 (loads, never executes); Scripting.start runs all loaded scripts
        bus.call_sync("org.kde.KWin", "/Scripting", "org.kde.kwin.Scripting", "start",
                      None, None, Gio.DBusCallFlags.NONE, 3000, None)
    except Exception as e:
        sys.stderr.write("kwin script load failed: %s\n" % e)

def lost(conn, name):
    sys.exit(1)

GLib.timeout_add(400, tick)
GLib.timeout_add(300, lambda: (wall(), False)[1])
Gio.bus_own_name_on_connection(bus, NAME, Gio.BusNameOwnerFlags.REPLACE, acquired, lost)
loop = GLib.MainLoop()
import signal
for sig in (signal.SIGTERM, signal.SIGINT):
    GLib.unix_signal_add(GLib.PRIORITY_HIGH, sig, lambda: (loop.quit(), False)[1])
try:
    loop.run()
finally:
    unload(SCRIPT_NAME)
    try: os.unlink(os.path.join(tempfile.gettempdir(), "clouva-barwatch-%d.js" % os.getpid()))
    except Exception: pass
