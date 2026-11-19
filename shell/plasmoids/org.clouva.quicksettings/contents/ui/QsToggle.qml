import QtQuick
import QtQuick.Layouts

// M3 Expressive small QS tile: round icon button (squircle when active) + label underneath
Item {
    id: q
    M3 { id: m3 }
    property string icon
    property string label
    property bool active: false
    property real iconSize: 22
    signal clicked()
    Layout.fillWidth: true
    Layout.preferredWidth: 1
    implicitHeight: btn.height + 6 + lbl.implicitHeight

    Rectangle {
        id: btn
        anchors.horizontalCenter: parent.horizontalCenter
        width: 56; height: 56
        radius: q.active ? 18 : 28
        Behavior on radius { NumberAnimation { duration: 260; easing.type: Easing.OutCubic } }
        color: q.active ? m3.primary : m3.containerHigh
        Behavior on color { ColorAnimation { duration: 220 } }
        readonly property color fg: q.active ? m3.fgPrimary : m3.fgSurface
        scale: ma.pressed ? 0.92 : 1
        Behavior on scale { NumberAnimation { duration: 220; easing.type: Easing.OutBack; easing.overshoot: 2.2 } }
        Rectangle { anchors.fill: parent; radius: parent.radius; color: btn.fg
                    opacity: ma.pressed ? 0.14 : ma.containsMouse ? 0.08 : 0
                    Behavior on opacity { NumberAnimation { duration: 160 } } }
        MaskIcon { anchors.centerIn: parent; width: q.iconSize; height: q.iconSize
                   source: q.icon; isMask: true; color: btn.fg }
        MouseArea { id: ma; anchors.fill: parent; hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor; onClicked: q.clicked() }
    }
    Text {
        id: lbl
        anchors.top: btn.bottom; anchors.topMargin: 6
        anchors.left: parent.left; anchors.right: parent.right
        horizontalAlignment: Text.AlignHCenter
        text: q.label
        color: m3.fgSurfaceVariant
        font.family: m3.font; font.pixelSize: 11; font.weight: Font.Medium
        elide: Text.ElideRight
    }
}
