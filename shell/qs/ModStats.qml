import QtQuick
import QtQuick.Layouts
// All system stats in ONE capsule: net · cpu · temp · ram. Click opens the same sys popup.
Module {
    id: m
    active: Ui.popup === "sys"
    readonly property var items: Cfg.get("statsItems")
    readonly property bool labels: Cfg.get("showLabels")
    spacing: 10
    component Item2: RowLayout {
        id: it
        required property string kind
        visible: m.items.indexOf(kind) >= 0
        spacing: 4
        Icon {
            visible: it.kind !== "net"
            name: it.kind === "cpu" ? "cpu-symbolic" : it.kind === "ram" ? "memory-symbolic" : "temperature-normal-symbolic"
            size: Cfg.get("iconSize"); color: m.fg
        }
        Txt {
            color: m.fg; font.pixelSize: Cfg.get("fontSize")
            font.features: { "tnum": 1 }
            text: it.kind === "cpu" ? Math.round(Stats.cpu) + "%"
                : it.kind === "ram" ? (m.labels ? Stats.ramUsed.toFixed(1) + " GB" : Math.round(Stats.ramPct) + "%")
                : it.kind === "temp" ? (Cfg.get("tempUnit") === "F" ? Math.round(Stats.temp * 9 / 5 + 32) + "°F" : Math.round(Stats.temp) + "°C")
                : "↓" + Stats.human(Stats.rx, Cfg.get("netBits")) + " ↑" + Stats.human(Stats.tx, Cfg.get("netBits"))
            Layout.minimumWidth: it.kind === "net" ? implicitWidth : 0
        }
    }
    Item2 { kind: "net" }
    Item2 { kind: "cpu" }
    Item2 { kind: "temp" }
    Item2 { kind: "ram" }
    onClicked: Ui.toggle("sys", m)
}
