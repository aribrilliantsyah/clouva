pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// File-operation progress (Dolphin / KIO copy, move, delete...). Plasma's notification applet used to draw this;
// with Quickshell as notification daemon nothing does, so libexec/clouva-jobs.py passively watches the
// org.kde.JobViewServer traffic on the session bus and streams JSON snapshots here. Read-only: it never touches the jobs.
Singleton {
    id: j
    readonly property bool enabled: Cfg.enabled("jobs")
    property var list: []                                   // all known jobs (running + recently finished)
    readonly property var running: list.filter(x => x.state === "run")
    readonly property int count: running.length
    readonly property bool any: list.length > 0
    readonly property real speed: running.reduce((a, x) => a + (x.suspended ? 0 : x.speed), 0)
    // overall percent of running jobs with a known total, else -1 (indeterminate)
    readonly property real percent: {
        let d = 0, t = 0
        for (const x of running) { if (x.total > 0) { d += x.done; t += x.total } }
        return t > 0 ? Math.min(100, d * 100 / t) : -1
    }

    function bytes(n) {
        if (n < 1024) return Math.round(n) + " B"
        const u = ["KB", "MB", "GB", "TB"]; let i = -1
        do { n /= 1024; i++ } while (n >= 1024 && i < 3)
        return n.toFixed(n < 10 ? 2 : n < 100 ? 1 : 0) + " " + u[i]
    }
    function rate(n) { return bytes(n) + "/s" }
    function dur(s) {
        s = Math.round(s)
        if (s < 60) return s + "s"
        if (s < 3600) return Math.floor(s / 60) + "m " + (s % 60) + "s"
        return Math.floor(s / 3600) + "h " + Math.floor(s % 3600 / 60) + "m"
    }
    function eta(x) { return x.total > 0 && x.speed > 0 && x.done < x.total ? dur((x.total - x.done) / x.speed) : "" }
    function base(p) { const s = String(p || "").replace(/\/+$/, ""); const i = s.lastIndexOf("/"); return decodeURIComponent(i >= 0 ? s.slice(i + 1) : s) }
    function dirOf(p) { const s = String(p || "").replace(/\/+$/, ""); const i = s.lastIndexOf("/"); return decodeURIComponent(i > 0 ? s.slice(0, i) : s) }

    // Stop = SIGTERM to the kioworker that holds the destination file (Dolphin's own cancel can hang on MTP).
    // A job with no live worker is just hidden. The daemon replies by publishing the new list.
    function stop(id) { if (proc.running) proc.write("stop " + id + "\n") }
    function stopAll() { for (const x of running) stop(x.id) }
    function clearDone() { if (proc.running) proc.write("clear\n") }

    Process {
        id: proc
        running: j.enabled
        stdinEnabled: true
        command: ["python3", Quickshell.shellDir + "/../libexec/clouva-jobs.py"]
        stdout: SplitParser {
            onRead: (line) => { try { j.list = JSON.parse(line).jobs } catch (e) {} }
        }
        onRunningChanged: if (!running && j.enabled) restart.start(); else if (!running) j.list = []
    }
    Timer { id: restart; interval: 3000; onTriggered: proc.running = j.enabled }
}
