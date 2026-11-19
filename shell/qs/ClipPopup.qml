import QtQuick
import QtQuick.Layouts

Popup {
    id: p
    contentW: 380
    Connections { target: Ui; function onPopupChanged() { if (Ui.popup === "clip") Clip.refresh() } }
    Column {
        width: p.contentW; spacing: 8
        RowLayout {
            width: parent.width
            Txt { text: "Clipboard"; font.pixelSize: 18; font.weight: Font.Medium; Layout.fillWidth: true }
            Chip { text: "Clear all"; visible: Clip.count > 0; onClicked: Clip.wipe() }
        }
        Item {
            width: parent.width; height: 120; visible: Clip.count === 0
            Column { anchors.centerIn: parent; spacing: 8
                Icon { anchors.horizontalCenter: parent.horizontalCenter; src: Qt.resolvedUrl("glyphs/clipboard.svg"); size: 36; color: Theme.fgDim }
                Txt { text: "Nothing copied yet"; variant: true } }
        }
        Flickable {
            visible: Clip.count > 0
            width: parent.width; height: Math.min(420, lst.height)
            contentHeight: lst.height; clip: true; boundsBehavior: Flickable.StopAtBounds
            Column {
                id: lst; width: parent.width; spacing: 4
                Repeater {
                    model: Clip.items
                    delegate: Rectangle {
                        id: row
                        required property var modelData
                        width: lst.width; height: 44; radius: 14
                        color: ma.containsMouse ? Theme.containerHighest : Theme.containerHigh
                        Behavior on color { ColorAnimation { duration: 100 } }
                        MouseArea {
                            id: ma; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                            onClicked: { Clip.paste(row.modelData); Ui.close() }
                        }
                        RowLayout {
                            anchors.fill: parent; anchors.leftMargin: 14; anchors.rightMargin: 8; spacing: 8
                            Txt {
                                Layout.fillWidth: true
                                text: row.modelData.image ? "Image · " + row.modelData.text : row.modelData.text
                                variant: row.modelData.image
                            }
                            Rectangle {
                                width: 28; height: 28; radius: 14
                                color: xm.containsMouse ? Theme.alpha(Theme.fg, 0.14) : "transparent"
                                Txt { anchors.centerIn: parent; text: "✕"; font.pixelSize: 12; variant: true }
                                MouseArea { id: xm; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: Clip.remove(row.modelData) }
                            }
                        }
                    }
                }
            }
        }
    }
}
