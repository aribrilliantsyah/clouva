import QtQuick
import QtQuick.Layouts
// Quick settings tile. splitClick: icon disc toggles, label opens details.
Rectangle {
    id: t
    property string icon
    property url src
    property string label
    property string sublabel: ""
    property bool active: false
    property bool split: false
    property bool chevron: false
    property bool round: false      // 4-col round toggle (icon only, label below)
    signal toggled()
    signal opened()
    implicitHeight: round ? 78 : 56
    color: "transparent"
    readonly property color fg: active ? Theme.fgOnContainer : Theme.fg

    Rectangle {
        id: body
        visible: !t.round
        anchors.fill: parent
        radius: t.active ? height * 0.36 : height / 2
        Behavior on radius { NumberAnimation { duration: 260; easing.type: Easing.OutCubic } }
        color: t.active ? Theme.primaryContainer : Theme.containerHigh
        Behavior on color { ColorAnimation { duration: 220 } }
        scale: bma.pressed ? 0.97 : 1
        Behavior on scale { NumberAnimation { duration: 200; easing.type: Easing.OutBack; easing.overshoot: 2 } }
        Rectangle { anchors.fill: parent; radius: parent.radius; color: t.fg; opacity: bma.pressed ? 0.12 : bma.containsMouse ? 0.06 : 0 }
        Rectangle {
            id: disc
            width: 40; height: 40; radius: 20
            anchors.left: parent.left; anchors.leftMargin: 8; anchors.verticalCenter: parent.verticalCenter
            color: t.split ? Theme.alpha(t.fg, 0.12) : "transparent"
            Icon { anchors.centerIn: parent; name: t.icon; src: t.src; size: 20; color: t.fg }
            MouseArea { anchors.fill: parent; enabled: t.split; cursorShape: Qt.PointingHandCursor; onClicked: t.toggled() }
        }
        ColumnLayout {
            anchors.left: disc.right; anchors.leftMargin: 8
            anchors.right: parent.right; anchors.rightMargin: t.chevron ? 30 : 12
            anchors.verticalCenter: parent.verticalCenter
            spacing: -1
            Txt { text: t.label; color: t.fg; Layout.fillWidth: true; font.weight: Font.DemiBold }
            Txt { text: t.sublabel; color: Theme.alpha(t.fg, 0.75); font.pixelSize: 12; Layout.fillWidth: true; visible: text !== "" }
        }
        Icon { visible: t.chevron; anchors.right: parent.right; anchors.rightMargin: 12; anchors.verticalCenter: parent.verticalCenter
               name: "go-next-symbolic"; size: 14; color: t.fg }
        MouseArea {
            id: bma
            anchors.fill: parent; anchors.leftMargin: t.split ? 56 : 0
            hoverEnabled: true; cursorShape: Qt.PointingHandCursor
            onClicked: t.split ? t.opened() : t.toggled()
        }
    }
    // round variant
    Item {
        visible: t.round
        anchors.fill: parent
        Rectangle {
            id: rd
            width: 52; height: 52
            anchors.horizontalCenter: parent.horizontalCenter; anchors.top: parent.top
            radius: t.active ? 18 : 26
            Behavior on radius { NumberAnimation { duration: 260; easing.type: Easing.OutCubic } }
            color: t.active ? Theme.primaryContainer : Theme.containerHigh
            Behavior on color { ColorAnimation { duration: 220 } }
            scale: rma.pressed ? 0.92 : 1
            Behavior on scale { NumberAnimation { duration: 200; easing.type: Easing.OutBack; easing.overshoot: 2 } }
            Rectangle { anchors.fill: parent; radius: parent.radius; color: t.fg; opacity: rma.containsMouse ? 0.07 : 0 }
            Icon { anchors.centerIn: parent; name: t.icon; src: t.src; size: 22; color: t.fg }
            MouseArea { id: rma; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: t.toggled() }
        }
        Txt { anchors.top: rd.bottom; anchors.topMargin: 5; anchors.left: parent.left; anchors.right: parent.right
              horizontalAlignment: Text.AlignHCenter; text: t.label; font.pixelSize: 11; variant: true }
    }
}
