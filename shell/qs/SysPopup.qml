import QtQuick
import QtQuick.Layouts

Popup {
    id: p
    contentW: 340
    Component.onCompleted: {}
    Connections { target: Ui; function onPopupChanged() { Stats.wantTop = Ui.popup === "sys" } }
    component Block: Rectangle {
        id: b
        property string title; property string value; property var hist: []; property real hmax: 100; property color col: Theme.primary
        property string sub: ""
        width: p.contentW; height: 92; radius: 20; color: Theme.containerHigh
        clip: true
        Spark { anchors.left: parent.left; anchors.right: parent.right; anchors.bottom: parent.bottom; height: 44; values: b.hist; max: b.hmax; color: b.col }
        Column {
            x: 16; y: 12; spacing: 0
            Txt { text: b.title; variant: true; font.pixelSize: 12 }
            Txt { text: b.value; font.pixelSize: 22; font.weight: Font.Medium; font.features: { "tnum": 1 } }
        }
        Txt { visible: b.sub !== ""; anchors.right: parent.right; anchors.rightMargin: 16; y: 14; text: b.sub; variant: true; font.pixelSize: 12 }
    }
    Column {
        width: p.contentW; spacing: 8
        Block { title: "CPU"; value: Math.round(Stats.cpu) + "%"; hist: Stats.cpuHist; sub: Stats.temp > 0 ? (Cfg.get("tempUnit") === "F" ? Math.round(Stats.temp * 9 / 5 + 32) + "°F" : Math.round(Stats.temp) + "°C") : "" }
        Block { title: "Memory"; value: Stats.ramUsed.toFixed(1) + " / " + Stats.ramTotal.toFixed(1) + " GB"; hist: []; sub: Math.round(Stats.ramPct) + "%"
                Rectangle { anchors.left: parent.left; anchors.bottom: parent.bottom; height: 8; width: parent.width * Stats.ramPct / 100; color: Theme.primary } }
        Block { title: "Download"; value: Stats.human(Stats.rx, Cfg.get("netBits")); hist: Stats.rxHist; hmax: 0; col: Theme.primary }
        Block { title: "Upload"; value: Stats.human(Stats.tx, Cfg.get("netBits")); hist: Stats.txHist; hmax: 0; col: Theme.alpha(Theme.fg, 0.7) }
        Rectangle {
            width: p.contentW; height: tcol.implicitHeight + 24; radius: 20; color: Theme.containerHigh
            visible: Stats.top !== ""
            Column {
                id: tcol; x: 16; y: 12; width: parent.width - 32; spacing: 3
                Txt { text: "Top processes"; variant: true; font.pixelSize: 12 }
                Repeater {
                    model: Stats.top.split("\n").filter(l => l.trim() !== "").slice(0, 4)
                    delegate: RowLayout {
                        required property string modelData
                        width: tcol.width
                        Txt { text: modelData.trim().split(/\s+/)[0]; Layout.fillWidth: true }
                        Txt { text: modelData.trim().split(/\s+/)[1] + "%"; variant: true; font.features: { "tnum": 1 } }
                    }
                }
            }
        }
        Row { spacing: 8
            Chip { text: "System monitor"; onClicked: { Ui.close(); Sys.open("plasma-systemmonitor") } }
            Chip { text: Cfg.get("netBits") ? "Show bytes" : "Show bits"; onClicked: Cfg.set("netBits", !Cfg.get("netBits")) }
        }
    }
}
