#!/usr/bin/env python3
"""Passive KDE job-progress watcher for the Clouva bar.

Dolphin/KIO report file-operation progress to org.kde.JobViewServer (owned by plasmashell).
Quickshell runs the notification daemon now, so nothing draws that progress. This script
listens on the session bus (BecomeMonitor, read-only, never owns a name, never touches the
jobs) and prints one JSON snapshot per change on stdout:

  {"jobs":[{"id","app","title","src","dst","done","total","percent","speed","files","filesTotal",
            "elapsed","suspended","state":"run|done|error"}]}
"""
import json, os, signal, sys, time
from urllib.parse import unquote
import gi
gi.require_version("Gio", "2.0")
from gi.repository import Gio, GLib

KEEP_DONE = 6.0     # seconds a finished job stays listed
jobs = {}           # path -> dict
dirty = False
last_out = ""


def job(path):
    j = jobs.get(path)
    if j is None:
        j = jobs[path] = dict(id=path, title="", src="", dst="", done=0, total=0, percent=0,
                              speed=0, files=0, filesTotal=0, elapsed=0, suspended=False,
                              state="run", t0=time.time(), tend=0, seen=time.time())
    return j


def apply_v3(j, d):
    m = {"title": "title", "processedBytes": "done", "totalBytes": "total", "percent": "percent",
         "speed": "speed", "processedFiles": "files", "totalFiles": "filesTotal",
         "descriptionValue1": "src", "descriptionValue2": "dst", "suspended": "suspended"}
    for k, v in d.items():
        if k in m:
            j[m[k]] = v
        elif k == "elapsedTime":
            j["elapsed"] = int(v) // 1000
        elif k == "destUrl" and not j["dst"]:
            j["dst"] = str(v)
        elif k == "errorText" and v:
            j["state"] = "error"
    if j["total"] and not d.get("percent"):
        j["percent"] = int(min(100, j["done"] * 100 / j["total"]))


def finish(j, err=False):
    j["state"] = "error" if err else "done"
    j["tend"] = time.time()
    j["speed"] = 0
    if not err:
        j["percent"] = 100


def on_msg(conn, msg, incoming):
    global dirty
    try:
        if msg.get_message_type() != Gio.DBusMessageType.METHOD_CALL:
            return msg
        iface, member, path = msg.get_interface(), msg.get_member(), msg.get_path() or ""
        if iface not in ("org.kde.JobViewV2", "org.kde.JobViewV3") or "/jobs/JobView_" not in path:
            return msg
        body = msg.get_body()
        args = body.unpack() if body is not None else ()
        GLib.idle_add(handle, iface, member, path, args)
    except Exception as e:
        print("filter:", e, file=sys.stderr)
    return msg


def handle(iface, member, path, a):
    global dirty
    j = job(path)
    j["seen"] = time.time()
    hidden.discard(path)
    dirty = True
    if iface == "org.kde.JobViewV3":
        if member == "update" and a:
            apply_v3(j, a[0])
        elif member == "terminate":
            finish(j, bool(a and a[0] not in (0,)))
    else:   # V2 (older clients)
        if member == "setPercent": j["percent"] = int(a[0])
        elif member == "setSpeed": j["speed"] = int(a[0])
        elif member == "setInfoMessage": j["title"] = a[0]
        elif member == "setSuspended": j["suspended"] = bool(a[0])
        elif member == "setProcessedAmount" and a[1] == "bytes": j["done"] = int(a[0])
        elif member == "setTotalAmount" and a[1] == "bytes": j["total"] = int(a[0])
        elif member == "setDescriptionField":
            if a[1] in ("Source", "source"): j["src"] = a[2]
            elif a[1] in ("Destination", "destination"): j["dst"] = a[2]
        elif member == "setError": finish(j, True)
        elif member == "terminate": finish(j, bool(a and a[0]))
        if j["total"]: j["percent"] = int(min(100, j["done"] * 100 / j["total"]))
    return False


def norm(p):
    p = str(p or "")
    if p.startswith("file://"):
        p = unquote(p[7:])
    return os.path.realpath(p) if p.startswith("/") else p


def find_workers(dst):
    """kioworker processes that currently hold the job's destination file open (the one actually copying)."""
    dst = norm(dst)
    out = []
    if not dst.startswith("/"):
        return out
    me = os.getpid()
    for pid in filter(str.isdigit, os.listdir("/proc")):
        pid = int(pid)
        if pid == me:
            continue
        try:
            with open("/proc/%d/cmdline" % pid, "rb") as fh:
                cmd = fh.read().replace(b"\0", b" ")
            if b"kioworker" not in cmd:
                continue
            for fd in os.listdir("/proc/%d/fd" % pid):
                try:
                    if os.readlink("/proc/%d/fd/%s" % (pid, fd)) == dst:
                        out.append(pid); break
                except OSError:
                    pass
        except OSError:
            pass
    return out


hidden = set()


def stop_job(path):
    """Stop button: kill the worker doing the copy. If nothing is copying, just hide the stale entry."""
    global dirty
    j = jobs.get(path)
    if j is None:
        return
    pids = find_workers(j["dst"])
    for pid in pids:
        try: os.kill(pid, signal.SIGTERM)
        except OSError: pass
    if pids:
        def hard():
            for pid in pids:
                try: os.kill(pid, 0); os.kill(pid, signal.SIGKILL)
                except OSError: pass
            return False
        GLib.timeout_add(2500, hard)
        finish(j, True)
    else:
        hidden.add(path)
    dirty = True
    print("stop %s workers=%s" % (path, pids), file=sys.stderr, flush=True)


def on_stdin(fd, cond):
    line = sys.stdin.readline()
    if not line:
        return False
    parts = line.strip().split(" ", 1)
    if len(parts) == 2 and parts[0] == "stop":
        stop_job(parts[1])
    elif parts == ["clear"]:
        for p, j in jobs.items():
            if j["state"] != "run": hidden.add(p)
        global dirty; dirty = True
    return True


JOBS_PATH = "/org/kde/notificationmanager/jobs"
registered = set()


def poll_registry():
    """Ask plasmashell which JobView objects exist. Queued jobs register but stay silent until they start."""
    global registered, dirty
    try:
        r = qconn.call_sync("org.kde.JobViewServer", JOBS_PATH, "org.freedesktop.DBus.Introspectable",
                           "Introspect", None, GLib.VariantType("(s)"), Gio.DBusCallFlags.NONE, 1500, None)
        import re
        now = {JOBS_PATH + "/" + n for n in re.findall(r'<node name="(JobView_\d+)"', r.unpack()[0])}
    except Exception:
        return True
    for p in now - registered:
        job(p); dirty = True
    for p in registered - now:     # gone from the server = finished
        j = jobs.get(p)
        if j and j["state"] == "run": finish(j); dirty = True
    registered = now
    return True


def emit():
    global dirty, last_out
    now = time.time()
    for p in [p for p, j in jobs.items() if j["state"] != "run" and now - j["tend"] > KEEP_DONE]:
        del jobs[p]; dirty = True
    for j in jobs.values():   # client died without terminate(): drop silently after 30 s of silence
        if j["state"] == "run" and not j["suspended"] and now - j["seen"] > 30 and j["id"] not in registered: finish(j, True); j["tend"] = now - KEEP_DONE + 1
    for j in jobs.values():
        if j["state"] == "run": j["elapsed"] = max(j["elapsed"], int(now - j["t0"]))
    out = json.dumps({"jobs": [{k: v for k, v in j.items() if k not in ("t0", "tend", "seen")} for j in jobs.values() if j["id"] not in hidden]},
                     ensure_ascii=False)
    if out != last_out:
        last_out = out
        print(out, flush=True)
    dirty = False
    return True


conn = None
qconn = None     # normal connection for queries (a monitor connection cannot send calls)


def main():
    global conn, qconn
    qconn = Gio.bus_get_sync(Gio.BusType.SESSION, None)
    addr = Gio.dbus_address_get_for_bus_sync(Gio.BusType.SESSION, None)
    conn = Gio.DBusConnection.new_for_address_sync(
        addr, Gio.DBusConnectionFlags.AUTHENTICATION_CLIENT | Gio.DBusConnectionFlags.MESSAGE_BUS_CONNECTION,
        None, None)
    conn.add_filter(on_msg)
    rules = GLib.Variant("(asu)", ([
        "type='method_call',interface='org.kde.JobViewV3'",
        "type='method_call',interface='org.kde.JobViewV2'"], 0))
    conn.call_sync("org.freedesktop.DBus", "/org/freedesktop/DBus", "org.freedesktop.DBus.Monitoring",
                   "BecomeMonitor", rules, None, Gio.DBusCallFlags.NONE, -1, None)
    GLib.io_add_watch(sys.stdin.fileno(), GLib.IO_IN | GLib.IO_HUP, on_stdin)
    GLib.timeout_add(2000, poll_registry)
    poll_registry()
    GLib.timeout_add(400, emit)
    print(json.dumps({"jobs": []}), flush=True)
    GLib.MainLoop().run()


if __name__ == "__main__":
    main()
