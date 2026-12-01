pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Bar settings, persisted as JSON in ~/.config/clouva/bar.json (hot-reloaded).
// Everything the settings window edits lives here; the bar only reads these properties.
Singleton {
    id: root

    readonly property string path: Quickshell.env("HOME") + "/.config/clouva/bar.json"

    readonly property var defaults: ({
        position: "top",          // top | bottom
        style: "solid",           // solid | islands
        height: 36,
        margin: 0,                // gap to screen edges (floating look)
        radius: 0,                // bar corner radius (solid) / island radius
        opacity: 0.0,             // bar background alpha (0 = seamless, wallpaper shows through)
        dynamic: true,            // bar takes the colour of the window touching it (Mobile-style)
        popupOpacity: 1.0,        // popup card alpha
        itemStyle: "capsule",     // capsule | filled | square | flat
        itemRadius: -1,           // -1 = auto
        fontSize: 13,
        iconSize: 16,
        spacing: 2,               // gap between modules
        padding: 8,               // horizontal padding inside a module
        edge: 8,                  // padding at bar ends
        left:   ["hub", "clock", "weather"],
        center: [],
        right:  ["stats", "jobs", "tray", "clip", "notif", "quick"],
        off: [],                  // ids present in a region list but switched off (kept for ordering)
        clockFormat: "ddd, d MMM  HH:mm",
        clockSeconds: false,
        statsItems: ["net", "cpu", "temp", "ram"],   // shown inside the single "stats" capsule
        netBits: false,
        weatherLocation: "",
        tempUnit: "C",
        showLabels: true,         // "CPU 12%" vs just "12%"
        jobsAlways: false,        // file-transfer chip: false = only while something is copying
        toastSeconds: 6,
        toastPosition: "right"    // right | center | left
    })

    property var d: defaults
    property bool ready: false

    function get(k) { return d[k] !== undefined ? d[k] : defaults[k] }

    function _merge(o) {
        const r = {}
        for (const k in defaults) r[k] = (o && o[k] !== undefined && typeof o[k] === typeof defaults[k]) ? o[k] : defaults[k]
        if (o) for (const k in defaults) if (Array.isArray(defaults[k]) && !Array.isArray(o[k])) r[k] = defaults[k]
        return r
    }
    function set(k, v) {
        const n = Object.assign({}, d); n[k] = v
        d = n
        saveTimer.restart()
    }
    function reset() { d = _merge({}); saveTimer.restart() }

    // ---- module helpers: every module id lives in exactly one of left/center/right
    readonly property var allModules: ({
        hub:     { label: "Clouva hub",             icon: "system-search-symbolic" },
        clock:   { label: "Clock & calendar",  icon: "clock-symbolic" },
        weather: { label: "Weather",           icon: "weather-few-clouds-symbolic" },
        stats:   { label: "System stats (one pill)", icon: "cpu-symbolic" },
        net:     { label: "Network speed",     icon: "network-transmit-receive-symbolic" },
        cpu:     { label: "CPU",               icon: "cpu-symbolic" },
        ram:     { label: "Memory",            icon: "memory-symbolic" },
        temp:    { label: "Temperature",       icon: "temperature-normal-symbolic" },
        tray:    { label: "System tray",       icon: "applications-system-symbolic" },
        notif:   { label: "Notifications",     icon: "notifications-applet-symbolic" },
        jobs:    { label: "File transfers",   icon: "folder-download-symbolic" },
        clip:    { label: "Clipboard history", icon: "edit-paste-symbolic" },
        quick:   { label: "Quick settings",    icon: "preferences-system-symbolic" }
    })
    function regionOf(id) {
        for (const r of ["left", "center", "right"]) if (get(r).indexOf(id) >= 0) return r
        return ""
    }
    function moveTo(id, region) {
        const n = Object.assign({}, d)
        for (const r of ["left", "center", "right"]) n[r] = get(r).filter(x => x !== id)
        n[region] = n[region].concat([id])
        d = n; saveTimer.restart()
    }
    function shift(id, delta) {
        const r = regionOf(id); if (!r) return
        const a = get(r).slice(); const i = a.indexOf(id); const j = i + delta
        if (j < 0 || j >= a.length) return
        a.splice(i, 1); a.splice(j, 0, id)
        set(r, a)
    }
    function enabled(id) { return regionOf(id) !== "" && get("off").indexOf(id) < 0 }
    function setEnabled(id, on) {
        if (on) {
            set("off", get("off").filter(x => x !== id))
            if (!regionOf(id)) moveTo(id, "right")
        } else {
            set("off", get("off").concat([id]))
        }
    }
    function visibleIn(region) { return get(region).filter(id => get("off").indexOf(id) < 0 && allModules[id]) }

    Timer { id: saveTimer; interval: 250; onTriggered: root.save() }
    function save() {
        file.setText(JSON.stringify(root.d, null, 2) + "\n")
    }

    FileView {
        id: file
        path: root.path
        watchChanges: true
        atomicWrites: true
        printErrors: false
        onLoaded: {
            try {
                const o = JSON.parse(file.text())
                const m = root._merge(o)
                if (JSON.stringify(m) !== JSON.stringify(root.d)) root.d = m
            } catch (e) { console.warn("bar.json:", e) }
            root.ready = true
        }
        onLoadFailed: { root.ready = true; root.save() }
        onFileChanged: reload()
    }
    Process { running: true; command: ["mkdir", "-p", Quickshell.env("HOME") + "/.config/clouva"] }
}
