pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Mobile-style status bar: when a window reaches the bar, the bar takes that window's titlebar
// colour (and flips text/icons to white or dark by luminance). Fed by bin/clouva-barwatch.
Singleton {
    id: t
    property bool active: false
    property color color: "transparent"
    readonly property bool enabled: Cfg.get("dynamic")
    property color wall: "transparent"       // wallpaper behind the bar when nothing touches it
    property bool wallKnown: false
    readonly property bool lit: enabled && active
    // text/icon colour: window colour when touching, else follow wallpaper luminance
    readonly property color base: lit ? color : wall
    readonly property bool darkBg: Theme.lum(base) < 0.55
    readonly property bool tinted: lit || (enabled && wallKnown && Cfg.get("opacity") < 0.5)
    readonly property color fg: !tinted ? Theme.fg : darkBg ? Qt.rgba(1, 1, 1, 0.96) : Theme.mix("#000000", base, 0.15)

    Process {
        id: p
        running: t.enabled
        command: [Quickshell.env("HOME") + "/.local/bin/clouva-barwatch"]
        stdout: SplitParser {
            onRead: (line) => {
                const l = line.trim()
                if (/^#[0-9a-fA-F]{6}$/.test(l)) { t.color = l; t.active = true }
                else if (/^w#[0-9a-fA-F]{6}$/.test(l)) { t.wall = l.substring(1); t.wallKnown = true }
                else t.active = false
            }
        }
        onRunningChanged: if (!running && t.enabled) restart.start()
    }
    Timer { id: restart; interval: 2000; onTriggered: p.running = true }
}
