import QtQuick
import org.kde.kirigami as Kirigami

// Clouva style thick pill slider: filled track + slim vertical handle.
Item {
    id: s
    M3 { id: m3 }
    property real from: 0
    property real to: 100
    property real value: 0
    property string icon
    readonly property bool pressed: ma.pressed
    signal moved(real v)
    signal released()

    implicitHeight: 40
    readonly property real frac: to > from ? Math.max(0, Math.min(1, (value - from) / (to - from))) : 0
    readonly property real handleGap: 5
    readonly property real usable: width - 4 - handleGap * 2
    // animated display fraction: smooth for external changes, direct while dragging
    property real shownFrac: frac
    Behavior on shownFrac { enabled: !ma.pressed; NumberAnimation { duration: 240; easing.type: Easing.OutCubic } }
    readonly property real handleX: 2 + handleGap + shownFrac * usable - 2

    // inactive track (right of handle)
    Rectangle {
        x: s.handleX + 4 + s.handleGap
        width: Math.max(0, s.width - x)
        height: parent.height
        radius: height / 2
        color: m3.containerHighest
        // keep the left side square-ish when touching the handle
        Rectangle { width: Math.min(parent.width, 8); height: parent.height; color: parent.color; radius: 4 }
    }
    // active track
    Rectangle {
        width: Math.max(height * 0.6, s.handleX - s.handleGap)
        height: parent.height
        radius: height / 2
        color: m3.primaryContainer
        Rectangle {
            visible: parent.width > 16
            anchors.right: parent.right
            width: 8; height: parent.height; color: parent.color; radius: 4
        }
        MaskIcon {
            visible: s.icon.length > 0 && parent.width > 40
            anchors.left: parent.left; anchors.leftMargin: 12
            anchors.verticalCenter: parent.verticalCenter
            width: 18; height: 18
            source: s.icon; isMask: true
            color: m3.fgPrimaryContainer
        }
    }
    // handle
    Rectangle {
        x: s.handleX
        width: ma.pressed ? 3 : 4
        height: parent.height + (ma.pressed ? 10 : 4)
        y: -(height - parent.height) / 2
        Behavior on height { NumberAnimation { duration: 200; easing.type: Easing.OutBack } }
        radius: 2
        color: m3.dark ? m3.primaryContainer : m3.mix(m3.primary, "#000000", 0.15)
    }

    MouseArea {
        id: ma
        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        preventStealing: true
        function upd(mx) {
            const f = Math.max(0, Math.min(1, (mx - 2 - s.handleGap) / s.usable))
            s.moved(s.from + f * (s.to - s.from))
        }
        onPressed: (m) => upd(m.x)
        onPositionChanged: (m) => { if (pressed) upd(m.x) }
        onReleased: s.released()
        onWheel: (w) => {
            const step = (s.to - s.from) / 20
            s.moved(Math.max(s.from, Math.min(s.to, s.value + (w.angleDelta.y > 0 ? step : -step))))
        }
    }
}
