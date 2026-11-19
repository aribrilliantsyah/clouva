import QtQuick
Rectangle {
    id: t
    property bool checked: false
    signal toggled(bool v)
    implicitWidth: 44; implicitHeight: 26; radius: 13
    color: checked ? Theme.primary : Theme.containerHighest
    border.width: checked ? 0 : 1.5; border.color: Theme.alpha(Theme.fg, 0.35)
    Behavior on color { ColorAnimation { duration: 140 } }
    Rectangle {
        width: t.checked ? 18 : 12; height: width; radius: width / 2
        anchors.verticalCenter: parent.verticalCenter
        x: t.checked ? parent.width - width - 4 : 7
        color: t.checked ? Theme.fgOnPrimary : Theme.alpha(Theme.fg, 0.55)
        Behavior on x { NumberAnimation { duration: 160; easing.type: Easing.OutCubic } }
        Behavior on width { NumberAnimation { duration: 160 } }
    }
    MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: t.toggled(!t.checked) }
}
