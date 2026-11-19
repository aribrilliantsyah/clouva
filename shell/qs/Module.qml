import QtQuick
import QtQuick.Layouts

// One bar module: background shape follows Cfg.itemStyle. Content goes in `row`.
Rectangle {
    id: m
    property bool active: false
    property alias hovered: ma.containsMouse
    default property alias content: row.data
    property bool clickable: true
    property real spacing: 5
    property bool solid: false      // always draw the capsule fill, whatever itemStyle says
    property bool want: true
    visible: want
    signal clicked(var mouse)
    signal wheel(var wheel)

    readonly property string st: solid ? "filled" : Cfg.get("itemStyle")
    readonly property real h: Cfg.get("height") - 2 * Math.min(Cfg.get("margin"), 6) - 8
    implicitHeight: Math.max(18, Math.min(Cfg.get("height") - 6, h))
    implicitWidth: row.implicitWidth + Cfg.get("padding") * 2
    radius: Cfg.get("itemRadius") >= 0 ? Math.min(Cfg.get("itemRadius"), height / 2)
          : st === "square" ? 8 : st === "flat" ? 8 : height / 2
    readonly property bool lit: BarTint.tinted
    color: active ? Theme.primaryContainer
         : lit ? ((st === "filled" || st === "square") ? Theme.alpha(BarTint.fg, ma.containsMouse ? 0.22 : 0.13)
                   : ma.containsMouse && clickable ? Theme.alpha(BarTint.fg, 0.14) : "transparent")
         : (st === "filled" || st === "square") ? (ma.containsMouse ? Theme.containerHighest : Theme.containerHigh)
         : ma.containsMouse && clickable ? Theme.alpha(Theme.fg, 0.08) : "transparent"
    Behavior on color { ColorAnimation { duration: 140 } }
    readonly property color fg: active ? Theme.fgOnContainer : lit ? BarTint.fg : Theme.fg

    RowLayout {
        id: row
        anchors.centerIn: parent
        spacing: m.spacing
    }
    MouseArea {
        id: ma
        anchors.fill: parent
        hoverEnabled: true
        enabled: m.clickable
        acceptedButtons: Qt.LeftButton | Qt.MiddleButton | Qt.RightButton
        cursorShape: m.clickable ? Qt.PointingHandCursor : Qt.ArrowCursor
        onClicked: (e) => m.clicked(e)
        onWheel: (e) => m.wheel(e)
    }
}
