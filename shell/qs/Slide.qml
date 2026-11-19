import QtQuick
// Pill slider (drag or click). value in [from,to]; `moved(v)` while the user drags.
Item {
    id: s
    property real from: 0
    property real to: 100
    property real value: 0
    property string icon: ""
    property bool big: false
    property real step: 0            // 0 = continuous
    signal moved(real v)
    implicitHeight: big ? 44 : 22
    implicitWidth: 160
    readonly property real frac: to > from ? Math.max(0, Math.min(1, (value - from) / (to - from))) : 0
    Rectangle {
        id: track
        anchors.fill: parent; radius: height / 2
        color: Theme.containerHighest
        Rectangle {
            width: Math.max(parent.height, parent.width * s.frac); height: parent.height; radius: height / 2
            color: Theme.primary
            Behavior on width { enabled: !ma.pressed; NumberAnimation { duration: 120 } }
        }
        Icon {
            visible: s.icon !== ""
            anchors.left: parent.left; anchors.leftMargin: 14; anchors.verticalCenter: parent.verticalCenter
            name: s.icon; size: 18
            color: s.frac > 0.07 ? Theme.fgOnPrimary : Theme.fg
        }
    }
    MouseArea {
        id: ma
        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        function upd(x) {
            let f = Math.max(0, Math.min(1, x / width))
            let v = s.from + f * (s.to - s.from)
            if (s.step > 0) v = Math.round(v / s.step) * s.step
            s.moved(v)
        }
        onPressed: (e) => upd(e.x)
        onPositionChanged: (e) => { if (pressed) upd(e.x) }
    }
}
