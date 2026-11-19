import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Widgets

// Custom tray menu rendered from the item's dbusmenu (replaces KDE's native menu).
Popup {
    id: p
    contentW: 250
    padding: 8
    property var stack: []           // parent QsMenuEntry chain for submenus
    readonly property var current: stack.length ? stack[stack.length - 1] : (Ui.trayItem ? Ui.trayItem.menu : null)
    Connections { target: Ui; function onTrayItemChanged() { p.stack = [] } }
    QsMenuOpener { id: opener; menu: p.current }

    Column {
        width: p.contentW; spacing: 1
        Rectangle {
            visible: p.stack.length > 0
            width: parent.width; height: 36; radius: 18; color: bma.containsMouse ? Theme.containerHighest : "transparent"
            Row { x: 10; anchors.verticalCenter: parent.verticalCenter; spacing: 8
                Icon { name: "go-previous-symbolic"; size: 14 }
                Txt { text: p.stack.length ? p.stack[p.stack.length - 1].text.replace(/&/g, "") : "Back" } }
            MouseArea { id: bma; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: p.stack = p.stack.slice(0, -1) }
        }
        Repeater {
            model: opener.children
            delegate: Item {
                id: row
                required property var modelData
                width: p.contentW; height: modelData.isSeparator ? 9 : 36
                Rectangle { visible: row.modelData.isSeparator; anchors.centerIn: parent; width: parent.width - 20; height: 1; color: Theme.outline }
                Rectangle {
                    visible: !row.modelData.isSeparator
                    anchors.fill: parent; radius: 18
                    color: ma.containsMouse && row.modelData.enabled ? Theme.containerHighest : "transparent"
                    RowLayout {
                        anchors.fill: parent; anchors.leftMargin: 12; anchors.rightMargin: 12; spacing: 8
                        Item { Layout.preferredWidth: 18; Layout.preferredHeight: 18
                            Icon { visible: row.modelData.buttonType !== 0 && row.modelData.checkState === Qt.Checked; anchors.centerIn: parent; name: "checkmark-symbolic"; size: 14 }
                            IconImage { visible: row.modelData.icon !== "" && row.modelData.buttonType === 0; anchors.fill: parent; source: row.modelData.icon } }
                        Txt { Layout.fillWidth: true; text: row.modelData.text.replace(/&(.)/g, "$1"); opacity: row.modelData.enabled ? 1 : 0.4 }
                        Icon { visible: row.modelData.hasChildren; name: "go-next-symbolic"; size: 12 }
                    }
                    MouseArea {
                        id: ma; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            if (!row.modelData.enabled) return
                            if (row.modelData.hasChildren) p.stack = p.stack.concat([row.modelData])
                            else { row.modelData.triggered(); Ui.close() }
                        }
                    }
                }
            }
        }
    }
}
