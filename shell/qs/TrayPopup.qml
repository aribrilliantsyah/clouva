import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Widgets
import Quickshell.Services.SystemTray

// Everything running in the background (StatusNotifier items) as an icon grid.
Popup {
    id: p
    readonly property int cols: 5
    contentW: Math.max(220, Math.min(cols, Math.max(1, SystemTray.items.values.length)) * 48 + 8)
    Column {
        width: p.contentW; spacing: 8
        Txt { text: "Running in background"; font.pixelSize: 14; font.weight: Font.Medium; leftPadding: 6 }
        Flow {
            width: parent.width; spacing: 4
            Repeater {
                model: SystemTray.items
                delegate: Item {
                    id: it
                    required property var modelData
                    width: 44; height: 44
                    // tray icons are drawn for dark panels (often white/pale): a mid-tone tint keeps both pale and dark glyphs visible
                    Rectangle {
                        anchors.fill: parent; radius: 14
                        color: Theme.alpha(Theme.trayTile, ma.containsMouse ? 0.9 : 0.55)
                        Behavior on color { ColorAnimation { duration: 120 } }
                    }
                    IconImage { anchors.centerIn: parent; width: 20; height: 20; source: it.modelData.icon; smooth: true; mipmap: true }
                    MouseArea {
                        id: ma; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                        acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
                        onClicked: (e) => {
                            if (e.button === Qt.LeftButton && !it.modelData.onlyMenu) { it.modelData.activate(); Ui.close() }
                            else if (e.button === Qt.MiddleButton) it.modelData.secondaryActivate()
                            else if (it.modelData.hasMenu) { Ui.trayItem = it.modelData; Ui.openAt("traymenu", it) }
                        }
                        onWheel: (w) => it.modelData.scroll(w.angleDelta.y, false)
                    }
                }
            }
        }
        Txt { visible: SystemTray.items.values.length === 0; text: "Nothing running"; variant: true; leftPadding: 6 }
    }
}
