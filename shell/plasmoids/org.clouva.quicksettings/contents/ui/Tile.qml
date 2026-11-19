import QtQuick
import QtQuick.Layouts
import org.kde.kirigami as Kirigami

// Pill-shaped Quick Settings tile (M3 Expressive style)
Rectangle {
    id: tile
    M3 { id: m3 }
    property string icon
    property string label
    property string sublabel: ""
    property bool active: false
    property bool available: true
    signal toggled()        // click on the icon disc
    signal opened()         // click on the label area
    property bool splitClick: false   // true: icon toggles, rest opens details
    property bool chevron: false      // show ">" : label area opens a detail page

    implicitHeight: 56
    opacity: available ? 1 : 0.45
    color: active ? m3.primaryContainer : m3.containerHigh
    Behavior on color { ColorAnimation { duration: 260; easing.type: Easing.OutCubic } }
    // M3 press feedback: slight squeeze, springy release
    scale: bodyArea.pressed || discArea.pressed ? 0.96 : 1
    Behavior on scale { NumberAnimation { duration: 220; easing.type: Easing.OutBack; easing.overshoot: 2.2 } }
    // active tiles morph toward a squircle (M3 Expressive shape morph)
    radius: active ? height * 0.36 : height / 2
    Behavior on radius { NumberAnimation { duration: 280; easing.type: Easing.OutCubic } }

    readonly property color fg: active ? m3.fgPrimaryContainer : m3.fgSurface

    Rectangle { // state layer
        anchors.fill: parent
        radius: parent.radius
        color: tile.fg
        opacity: bodyArea.pressed ? 0.12 : (bodyArea.containsMouse ? 0.06 : 0)
        Behavior on opacity { NumberAnimation { duration: 200; easing.type: Easing.OutCubic } }
    }

    Rectangle {
        id: disc
        width: 40; height: 40; radius: 20
        anchors.left: parent.left; anchors.leftMargin: 8
        anchors.verticalCenter: parent.verticalCenter
        color: tile.splitClick
               ? (tile.active ? m3.alpha(m3.fgPrimaryContainer, 0.14) : m3.alpha(m3.fgSurface, 0.08))
               : "transparent"
        Rectangle {
            anchors.fill: parent; radius: parent.radius; color: tile.fg
            opacity: discArea.pressed ? 0.16 : (discArea.containsMouse ? 0.08 : 0)
            Behavior on opacity { NumberAnimation { duration: 200; easing.type: Easing.OutCubic } }
            visible: tile.splitClick
        }
        MaskIcon {
            anchors.centerIn: parent
            width: 20; height: 20
            source: tile.icon
            isMask: true
            color: tile.fg
            scale: tile.active ? 1.0 : 0.92
            Behavior on scale { NumberAnimation { duration: 260; easing.type: Easing.OutBack } }
        }
        MouseArea {
            id: discArea
            anchors.fill: parent
            enabled: tile.splitClick && tile.available
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: tile.toggled()
        }
    }

    ColumnLayout {
        anchors.left: disc.right; anchors.leftMargin: 10
        anchors.right: chev.visible ? chev.left : parent.right
        anchors.rightMargin: chev.visible ? 2 : 14
        anchors.verticalCenter: parent.verticalCenter
        spacing: 0
        Text {
            Layout.fillWidth: true
            text: tile.label
            color: tile.fg
            font.family: m3.font; font.pixelSize: 13; font.weight: Font.Medium
            elide: Text.ElideRight
        }
        Text {
            Layout.fillWidth: true
            visible: text.length > 0
            text: tile.sublabel
            color: Qt.rgba(tile.fg.r, tile.fg.g, tile.fg.b, 0.70)
            font.family: m3.font; font.pixelSize: 11; font.weight: Font.Normal
            elide: Text.ElideRight
        }
    }

    MaskIcon {
        id: chev
        visible: tile.chevron
        anchors.right: parent.right; anchors.rightMargin: 12
        anchors.verticalCenter: parent.verticalCenter
        width: 16; height: 16
        source: "go-next-symbolic"; isMask: true
        color: Qt.rgba(tile.fg.r, tile.fg.g, tile.fg.b, 0.7)
    }

    MouseArea {
        id: bodyArea
        anchors.fill: parent
        anchors.leftMargin: tile.splitClick ? 50 : 0
        z: -1
        enabled: tile.available
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: tile.splitClick ? tile.opened() : tile.toggled()
    }
}
