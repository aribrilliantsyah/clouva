pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Material-You palette from kdeglobals (same derivation as the plasmoids' M3.qml).
Singleton {
    id: t
    property color surface: "#dbe5fc"
    property color primary: "#005d97"
    property color text: "#0b1a2a"
    property color alt: "#cadbfd"     // Colors:Window BackgroundAlternate
    function lum(c) { return c.r * 0.299 + c.g * 0.587 + c.b * 0.114 }
    function mix(a, b, f) { a = Qt.color(a); b = Qt.color(b); return Qt.rgba(a.r + (b.r - a.r) * f, a.g + (b.g - a.g) * f, a.b + (b.b - a.b) * f, 1) }
    function alpha(c, a) { return Qt.rgba(c.r, c.g, c.b, a) }

    readonly property bool dark: lum(surface) < 0.5
    readonly property color fg: dark ? (lum(text) > 0.55 ? text : mix(Qt.rgba(1,1,1,1), primary, 0.10))
                                     : (lum(text) < 0.45 ? text : mix(Qt.rgba(0,0,0,1), primary, 0.12))
    readonly property color fgVariant: alpha(fg, 0.72)
    readonly property color fgDim: alpha(fg, 0.5)
    readonly property color container: dark ? surface : surface
    readonly property color containerHigh: dark ? alt : alt
    readonly property color containerHighest: dark ? mix(alt, primary, 0.16) : mix(alt, primary, 0.14)
    readonly property color primaryContainer: dark ? primary : mix(primary, surface, 0.78)
    // readable text on any filled background: white on dark fills, deep tinted ink on light ones
    function inkOn(bg) { return lum(bg) < 0.6 ? Qt.rgba(1, 1, 1, 1) : mix("#000000", primary, 0.25) }
    readonly property color fgOnContainer: lum(primaryContainer) < 0.6 ? "#ffffff" : mix("#000000", primary, 0.25)
    readonly property color fgOnPrimary: lum(primary) < 0.6 ? "#ffffff" : mix("#000000", primary, 0.25)
    readonly property color trayTile: mix(surface, primary, dark ? 0.45 : 0.62)
    readonly property color outline: alpha(fg, 0.12)
    readonly property color error: "#d93025"
    readonly property string font: "Roboto Flex"

    function parse(txt) {
        let sec = ""; const o = {}
        for (const line of txt.split("\n")) {
            const m = line.match(/^\[(.+)\]\s*$/)
            if (m) { sec = m[1]; continue }
            const kv = line.match(/^([A-Za-z]+)=(.*)$/)
            if (kv) o[sec + "|" + kv[1]] = kv[2]
        }
        function col(v, fb) {
            if (!v) return fb
            if (v[0] === "#") { const c = Qt.color(v.trim()); return c }
            const p = v.split(",").map(x => parseInt(x))
            if (p.length < 3 || p.some(isNaN)) return fb
            return Qt.rgba(p[0] / 255, p[1] / 255, p[2] / 255, 1)
        }
        surface = col(o["Colors:Window|BackgroundNormal"], surface)
        primary = col(o["Colors:Selection|BackgroundNormal"], primary)
        text = col(o["Colors:Window|ForegroundNormal"], text)
        alt = col(o["Colors:Window|BackgroundAlternate"], alt)
    }
    FileView {
        id: kg
        path: Quickshell.env("HOME") + "/.config/kdeglobals"
        watchChanges: true
        onLoaded: t.parse(kg.text())
        onFileChanged: reload()
    }
    // kwriteconfig replaces kdeglobals atomically, which drops inotify watches: poll as well
    Timer { interval: 1000; running: true; repeat: true; onTriggered: kg.reload() }
}
