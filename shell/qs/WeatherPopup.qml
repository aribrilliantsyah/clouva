import QtQuick
import QtQuick.Layouts

Popup {
    id: p
    contentW: 320
    Column {
        width: p.contentW; spacing: 12
        visible: Weather.ok
        RowLayout {
            width: parent.width; spacing: 14
            Icon { name: Weather.ok ? Weather.data.icon + "-symbolic" : ""; size: 52 }
            Column {
                Layout.fillWidth: true
                Txt { text: Weather.ok ? Weather.unit(Weather.data.temp) : ""; font.pixelSize: 36; font.weight: Font.Medium }
                Txt { text: Weather.ok ? Weather.data.desc : ""; variant: true; font.pixelSize: 14; width: parent.width }
            }
        }
        Txt { text: Weather.ok ? Weather.data.city + "  ·  Feels like " + Weather.unit(Weather.data.feels) + "  ·  H " + Weather.unit(Weather.data.hi) + " L " + Weather.unit(Weather.data.lo) : ""; variant: true; font.pixelSize: 12; width: parent.width }
        Row {
            spacing: 8
            Repeater {
                model: Weather.ok ? Weather.data.next : []
                delegate: Rectangle {
                    required property var modelData
                    width: (p.contentW - 16) / 3; height: 84; radius: 18; color: Theme.containerHigh
                    Column {
                        anchors.centerIn: parent; spacing: 4
                        Txt { anchors.horizontalCenter: parent.horizontalCenter; text: modelData.label; variant: true; font.pixelSize: 11 }
                        Icon { anchors.horizontalCenter: parent.horizontalCenter; name: modelData.icon + "-symbolic"; size: 24 }
                        Txt { anchors.horizontalCenter: parent.horizontalCenter; text: Weather.unit(modelData.t); font.weight: Font.DemiBold }
                    }
                }
            }
        }
        Row {
            spacing: 8
            Chip { text: "Refresh"; onClicked: Weather.refresh() }
            Chip { text: "Bar settings"; onClicked: { Ui.close(); Ui.settingsOpen = true } }
        }
    }
    Txt { visible: !Weather.ok; text: "Weather unavailable"; variant: true }
}
