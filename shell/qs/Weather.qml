pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Weather through the existing `clouva-info weather` feed (wttr.in, cached 20 min).
Singleton {
    id: w
    property var data: ({ ok: false })
    readonly property bool ok: data.ok === true
    function unit(v) {
        if (Cfg.get("tempUnit") === "F") return Math.round(Number(v) * 9 / 5 + 32) + "°"
        return v + "°"
    }
    function refresh() { if (!p.running) p.running = true }
    Process {
        id: p
        command: ["clouva-info", "weather"]
        environment: ({ CLOUVA_WEATHER_LOCATION: Cfg.get("weatherLocation") })
        stdout: StdioCollector { onStreamFinished: { try { w.data = JSON.parse(text) } catch (e) {} } }
    }
    Timer { interval: 20 * 60 * 1000; running: true; repeat: true; triggeredOnStart: true; onTriggered: w.refresh() }
    Connections { target: Cfg; function onDChanged() { wxDebounce.restart() } }
    Timer { id: wxDebounce; interval: 1500; onTriggered: { if (Cfg.get("weatherLocation") !== w._lastLoc) { w._lastLoc = Cfg.get("weatherLocation"); w.refresh() } } }
    property string _lastLoc: ""
}
