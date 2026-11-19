import QtQuick
import QtQuick.Layouts
Module {
    id: m
    property string kind: "cpu"
    active: Ui.popup === "sys"
    readonly property bool labels: Cfg.get("showLabels")
    Icon {
        visible: kind !== "net"
        name: kind === "net" ? "network-transmit-receive-symbolic" : kind === "cpu" ? "cpu-symbolic" : kind === "ram" ? "memory-symbolic" : "temperature-normal-symbolic"
        size: Cfg.get("iconSize"); color: m.fg
    }
    Txt {
        color: m.fg; font.pixelSize: Cfg.get("fontSize")
        font.features: { "tnum": 1 }
        text: kind === "cpu" ? Math.round(Stats.cpu) + "%"
            : kind === "ram" ? (labels ? Stats.ramUsed.toFixed(1) + " GB" : Math.round(Stats.ramPct) + "%")
            : kind === "temp" ? (Cfg.get("tempUnit") === "F" ? Math.round(Stats.temp * 9 / 5 + 32) + "°F" : Math.round(Stats.temp) + "°C")
            : "↓" + Stats.human(Stats.rx, Cfg.get("netBits")) + " ↑" + Stats.human(Stats.tx, Cfg.get("netBits"))
        Layout.minimumWidth: kind === "net" ? implicitWidth : 0
    }
    onClicked: Ui.toggle("sys", m)
}
