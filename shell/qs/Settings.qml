import QtQuick
import QtQuick.Layouts
import Quickshell

FloatingWindow {
    id: w
    visible: Ui.settingsOpen
    onVisibleChanged: if (!visible) Ui.settingsOpen = false
    title: "Bar settings"
    implicitWidth: 560; implicitHeight: 640
    minimumSize: Qt.size(480, 420)
    color: Theme.surface

    component Section: Txt { font.pixelSize: 12; font.weight: Font.DemiBold; variant: true; Layout.topMargin: 12 }
    component Choice: RowLayout {
        id: ch
        property string label; property string key; property var options: []; property bool numeric: false
        Layout.fillWidth: true; spacing: 6
        Txt { text: ch.label; Layout.preferredWidth: 130 }
        Flow { Layout.fillWidth: true; spacing: 6
            Repeater { model: ch.options
                delegate: Chip { required property var modelData
                    text: String(modelData.t !== undefined ? modelData.t : modelData)
                    on: Cfg.get(ch.key) === (modelData.v !== undefined ? modelData.v : modelData)
                    onClicked: Cfg.set(ch.key, modelData.v !== undefined ? modelData.v : modelData) } } }
    }
    component Num: RowLayout {
        id: nm
        property string label; property string key; property real from: 0; property real to: 100; property real step: 1; property real scale: 1
        Layout.fillWidth: true; spacing: 10
        Txt { text: nm.label; Layout.preferredWidth: 130 }
        Slide { Layout.fillWidth: true; from: nm.from; to: nm.to; step: nm.step; value: Cfg.get(nm.key) * nm.scale
            onMoved: (v) => Cfg.set(nm.key, v / nm.scale) }
        Txt { text: (Math.round(Cfg.get(nm.key) * nm.scale * 100) / 100).toString(); Layout.preferredWidth: 36; horizontalAlignment: Text.AlignRight; variant: true }
    }

    Rectangle { anchors.fill: parent; color: Theme.surface }
    Flickable {
        anchors.fill: parent; anchors.margins: 20
        contentHeight: col.implicitHeight; clip: true; boundsBehavior: Flickable.StopAtBounds
        ColumnLayout {
            id: col; width: parent.width; spacing: 10
            Txt { text: "Bar settings"; font.pixelSize: 22; font.weight: Font.Medium }

            Section { text: "LAYOUT" }
            Choice { label: "Position"; key: "position"; options: [{ t: "Top", v: "top" }, { t: "Bottom", v: "bottom" }] }
            Choice { label: "Style"; key: "style"; options: [{ t: "Solid bar", v: "solid" }, { t: "Floating islands", v: "islands" }] }
            Num { label: "Height"; key: "height"; from: 24; to: 64 }
            Num { label: "Edge gap"; key: "margin"; from: 0; to: 24 }
            Num { label: "Corner radius"; key: "radius"; from: 0; to: 32 }
            Choice { label: "Match window (mobile style)"; key: "dynamic"; options: [{ t: "On", v: true }, { t: "Off", v: false }] }
            Num { label: "Bar opacity"; key: "opacity"; from: 0; to: 100; scale: 100 }
            Num { label: "Popup opacity"; key: "popupOpacity"; from: 30; to: 100; scale: 100 }

            Section { text: "MODULES" }
            Choice { label: "Shape"; key: "itemStyle"; options: [{ t: "Capsule", v: "capsule" }, { t: "Filled", v: "filled" }, { t: "Square", v: "square" }, { t: "Flat", v: "flat" }] }
            Num { label: "Font size"; key: "fontSize"; from: 10; to: 20 }
            Num { label: "Icon size"; key: "iconSize"; from: 12; to: 28 }
            Num { label: "Spacing"; key: "spacing"; from: 0; to: 16 }
            Num { label: "Padding"; key: "padding"; from: 4; to: 20 }
            Choice { label: "Labels"; key: "showLabels"; options: [{ t: "Show", v: true }, { t: "Icon only", v: false }] }

            Section { text: "ORDER, SIDE & VISIBILITY" }
            Repeater {
                model: ["left", "center", "right"]
                delegate: ColumnLayout {
                    id: rg
                    required property string modelData
                    Layout.fillWidth: true; spacing: 4
                    Txt { text: modelData.charAt(0).toUpperCase() + modelData.slice(1); variant: true; font.pixelSize: 12 }
                    Txt { visible: Cfg.get(rg.modelData).length === 0; text: "—"; variant: true }
                    Repeater {
                        model: Cfg.get(rg.modelData)
                        delegate: Rectangle {
                            required property string modelData
                            Layout.fillWidth: true; implicitHeight: 44; radius: 22; color: Theme.containerHigh
                            RowLayout { anchors.fill: parent; anchors.leftMargin: 14; anchors.rightMargin: 8; spacing: 8
                                Icon { name: Cfg.allModules[modelData] ? Cfg.allModules[modelData].icon : ""; size: 18 }
                                Txt { text: Cfg.allModules[modelData] ? Cfg.allModules[modelData].label : modelData; Layout.fillWidth: true }
                                Chip { text: "◀"; visible: rg.modelData !== "left"; onClicked: Cfg.moveTo(modelData, rg.modelData === "right" ? "center" : "left") }
                                Chip { text: "↑"; onClicked: Cfg.shift(modelData, -1) }
                                Chip { text: "↓"; onClicked: Cfg.shift(modelData, 1) }
                                Chip { text: "▶"; visible: rg.modelData !== "right"; onClicked: Cfg.moveTo(modelData, rg.modelData === "left" ? "center" : "right") }
                                Toggle { checked: Cfg.enabled(modelData); onToggled: (v) => Cfg.setEnabled(modelData, v) }
                            }
                        }
                    }
                }
            }
            Txt { text: "Not on the bar"; variant: true; font.pixelSize: 12; Layout.topMargin: 6 }
            Flow {
                Layout.fillWidth: true; spacing: 6
                Repeater {
                    model: Object.keys(Cfg.allModules).filter(id => Cfg.regionOf(id) === "")
                    delegate: Chip { required property string modelData; text: "+ " + Cfg.allModules[modelData].label; onClicked: Cfg.moveTo(modelData, "right") }
                }
            }

            Section { text: "CLOCK & WEATHER" }
            Choice { label: "Clock format"; key: "clockFormat"; options: [{ t: "Tue, 14 Nov  19:43", v: "ddd, d MMM  HH:mm" }, { t: "19:43", v: "HH:mm" }, { t: "7:43 PM", v: "h:mm AP" }, { t: "Tue 14", v: "ddd d" }] }
            Choice { label: "Seconds"; key: "clockSeconds"; options: [{ t: "Off", v: false }, { t: "On", v: true }] }
            Choice { label: "Temperature"; key: "tempUnit"; options: [{ t: "°C", v: "C" }, { t: "°F", v: "F" }] }
            Choice { label: "Network speed"; key: "netBits"; options: [{ t: "Bytes/s", v: false }, { t: "Bits/s", v: true }] }

            Section { text: "FILE TRANSFERS" }
            Choice { label: "Transfer chip"; key: "jobsAlways"; options: [{ t: "Only while copying", v: false }, { t: "Always", v: true }] }

            Section { text: "NOTIFICATIONS" }
            Choice { label: "Toast position"; key: "toastPosition"; options: [{ t: "Left", v: "left" }, { t: "Center", v: "center" }, { t: "Right", v: "right" }] }
            Num { label: "Toast seconds"; key: "toastSeconds"; from: 2; to: 20 }

            Chip { text: "Reset to defaults"; Layout.topMargin: 14; onClicked: Cfg.reset() }
            Item { height: 10 }
        }
    }
}
