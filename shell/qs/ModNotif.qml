import QtQuick
import QtQuick.Layouts
Module {
    id: m
    active: Ui.popup === "notif"
    Item {
        readonly property real s: Cfg.get("iconSize") + 3
        implicitWidth: s; implicitHeight: s
        Icon {
            anchors.centerIn: parent; size: parent.s; color: m.fg
            src: Qt.resolvedUrl(Notifs.dnd ? "glyphs/bell-off.svg" : "glyphs/bell.svg")
        }
        // unread dot; count lives in the popup header
        Rectangle {
            visible: Notifs.count > 0 && !Notifs.dnd
            width: 8; height: 8; radius: 4
            anchors.right: parent.right; anchors.rightMargin: 0; anchors.top: parent.top; anchors.topMargin: 0
            color: Theme.error
            border.width: 1.5; border.color: m.active ? Theme.primaryContainer : Theme.alpha(Theme.container, 1)
        }
    }
    onClicked: Ui.toggle("notif", m)
}
