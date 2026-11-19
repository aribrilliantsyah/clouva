import QtQuick
import QtQuick.Layouts

Popup {
    id: p
    contentW: 380
    Column {
        width: p.contentW; spacing: 8
        RowLayout {
            width: parent.width
            Txt { text: "Notifications"; font.pixelSize: 18; font.weight: Font.Medium; Layout.fillWidth: true }
            Chip { text: Notifs.dnd ? "Do not disturb: on" : "Do not disturb"; on: Notifs.dnd; onClicked: Notifs.dnd = !Notifs.dnd }
            Chip { text: "Clear all"; visible: Notifs.count > 0; onClicked: Notifs.dismissAll() }
        }
        Item {
            width: parent.width; height: 120; visible: Notifs.count === 0
            Column { anchors.centerIn: parent; spacing: 8
                Icon { anchors.horizontalCenter: parent.horizontalCenter; src: Qt.resolvedUrl("glyphs/bell-off.svg"); size: 36; color: Theme.fgDim }
                Txt { text: "No notifications"; variant: true } }
        }
        Flickable {
            visible: Notifs.count > 0
            width: parent.width; height: Math.min(460, lst.implicitHeight)
            contentHeight: lst.implicitHeight; clip: true; boundsBehavior: Flickable.StopAtBounds
            Column {
                id: lst; width: parent.width; spacing: 8
                property real implicitHeight: childrenRect.height
                Repeater {
                    model: Notifs.history
                    delegate: NotifCard { required property var modelData; nt: modelData; cardW: p.contentW }
                }
            }
        }
    }
}
