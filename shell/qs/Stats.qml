pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// CPU / RAM / network speed / temperature, polled from /proc and /sys once a second.
Singleton {
    id: s
    property real cpu: 0            // 0..100
    property real ramUsed: 0        // GiB
    property real ramTotal: 0
    property real ramPct: 0
    property real rx: 0             // bytes/s
    property real tx: 0
    property real temp: 0           // °C
    property var cpuHist: []
    property var rxHist: []
    property var txHist: []
    property string top: ""         // top 3 processes by cpu

    property var _prev: null
    property var _prevNet: null
    property real _t: 0

    function human(bps, bits) {
        let v = bits ? bps * 8 : bps
        const u = bits ? ["b", "Kb", "Mb", "Gb"] : ["B", "KB", "MB", "GB"]
        let i = 0
        while (v >= 1000 && i < 3) { v /= 1000; i++ }
        return (v >= 100 || i === 0 ? Math.round(v) : v.toFixed(1)) + " " + u[i] + "/s"
    }
    function push(a, v) { const n = a.concat([v]); if (n.length > 60) n.shift(); return n }

    FileView { id: fStat; path: "/proc/stat" }
    FileView { id: fMem; path: "/proc/meminfo" }
    FileView { id: fNet; path: "/proc/net/dev" }

    function tick() {
        fStat.reload(); fMem.reload(); fNet.reload()
        // cpu
        const l = fStat.text().split("\n")[0].trim().split(/\s+/).slice(1).map(Number)
        const idle = l[3] + l[4]; const tot = l.reduce((a, b) => a + b, 0)
        if (_prev) {
            const dt = tot - _prev.tot, di = idle - _prev.idle
            if (dt > 0) cpu = Math.max(0, Math.min(100, 100 * (1 - di / dt)))
        }
        _prev = { tot: tot, idle: idle }
        cpuHist = push(cpuHist, cpu)
        // ram
        const m = {}
        for (const ln of fMem.text().split("\n")) { const p = ln.match(/^(\w+):\s+(\d+)/); if (p) m[p[1]] = Number(p[2]) }
        ramTotal = m.MemTotal / 1048576
        ramUsed = (m.MemTotal - m.MemAvailable) / 1048576
        ramPct = 100 * ramUsed / ramTotal
        // net
        let rxb = 0, txb = 0
        for (const ln of fNet.text().split("\n").slice(2)) {
            const p = ln.trim().split(/[:\s]+/)
            if (p.length < 10 || p[0] === "lo" || /^(veth|docker|br-|virbr|tun|tap)/.test(p[0])) continue
            rxb += Number(p[1]); txb += Number(p[9])
        }
        const now = Date.now()
        if (_prevNet) {
            const dt = (now - _prevNet.t) / 1000
            if (dt > 0) { rx = Math.max(0, (rxb - _prevNet.rx) / dt); tx = Math.max(0, (txb - _prevNet.tx) / dt) }
        }
        _prevNet = { rx: rxb, tx: txb, t: now }
        rxHist = push(rxHist, rx); txHist = push(txHist, tx)
    }
    Timer { interval: 1000; running: true; repeat: true; triggeredOnStart: true; onTriggered: s.tick() }

    // temperature: first hwmon with a k10temp/coretemp/amdgpu "Tctl|Package|edge" sensor, every 3s
    Process {
        id: tp
        command: ["sh", "-c", "for h in /sys/class/hwmon/hwmon*; do n=$(cat $h/name 2>/dev/null); case $n in k10temp|coretemp|zenpower) cat $h/temp1_input; exit;; esac; done; cat /sys/class/thermal/thermal_zone0/temp 2>/dev/null"]
        stdout: StdioCollector { onStreamFinished: { const v = Number(text.trim()); if (v > 0) s.temp = v / 1000 } }
    }
    Timer { interval: 3000; running: true; repeat: true; triggeredOnStart: true; onTriggered: tp.running = true }

    // top processes (only polled while the popup asks for it)
    property bool wantTop: false
    Process {
        id: topP
        command: ["sh", "-c", "ps -eo comm,pcpu --sort=-pcpu --no-headers | head -4"]
        stdout: StdioCollector { onStreamFinished: s.top = text.trim() }
    }
    Timer { interval: 2000; running: s.wantTop; repeat: true; triggeredOnStart: true; onTriggered: topP.running = true }
}
