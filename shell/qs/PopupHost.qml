import QtQuick
import Quickshell
import Quickshell.Wayland

// Popup card as an Overlay layer surface placed under (or above) the bar button that opened it.
// Click-outside is handled by this window's own full-screen backdrop (no xdg_popup grab: unreliable under KWin).
PanelWindow {
    id: w
    required property var bar
    property string name
    default property alias content: holder.data
    readonly property bool top: Cfg.get("position") === "top"
    readonly property real gap: 6
    readonly property real mg: Cfg.get("margin")

    readonly property bool open: Ui.popup === name && Ui.screenName === bar.screen.name
    // 0 = fully retracted above/below the bar, 1 = fully shown. Drives the Mobile-style shade slide.
    property real p: 0
    // horizontal placement must not depend on the window's own width (it is 0/100 before the surface is configured)
    readonly property real sw: bar.screen.width - 2 * w.mg
    property real latchX: 0

    screen: bar.screen
    // stays mapped (re-creating the layer surface on every open made the first frames jump); input is masked away while closed
    visible: true
    mask: (open || p > 0.001) ? null : emptyMask
    Region { id: emptyMask }
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.namespace: "clouva-popup"
    // Top (not Overlay): stays under fullscreen windows such as Spectacle's region picker
    WlrLayershell.layer: WlrLayer.Top
    WlrLayershell.keyboardFocus: open ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None

    // full-screen below the bar: empty area closes the popup, so no separate catcher layer is needed
    anchors { top: true; bottom: true; left: true; right: true }
    margins {
        top: w.top ? w.mg + Cfg.get("height") : 0
        bottom: w.top ? 0 : w.mg + Cfg.get("height")
    }
    MouseArea {
        anchors.fill: parent
        acceptedButtons: Qt.AllButtons
        enabled: w.open
        onPressed: Ui.close()
        onWheel: Ui.close()
    }

    onOpenChanged: { if (open) latchX = Ui.anchorX + w.mg; slide.stop(); slide.to = open ? 1 : 0; slide.duration = open ? 380 : 300
        slide.easing.type = open ? Easing.OutCubic : Easing.InCubic; slide.start() }
    NumberAnimation { id: slide; target: w; property: "p"; running: false }

    // clip box hugging the bar edge: the card slides out of / back into the bar like a pulled shade
    Item {
        id: clipper
        clip: true
        width: parent.width
        height: holder.height + w.gap + 48
        y: w.top ? 0 : parent.height - height
        // decorative: starts transparent so nothing shows while retracted
        Item {
            id: holder
            x: Math.max(4, Math.min(w.sw - width - 4, w.latchX - width / 2))
            readonly property real shown: w.top ? w.gap : clipper.height - height - w.gap
            readonly property real hidden: w.top ? -height - 64 : clipper.height + 64
            y: hidden + (shown - hidden) * w.p
            width: childrenRect.width; height: childrenRect.height
        focus: true
        Keys.onEscapePressed: Ui.close()
        // swallow clicks on the card itself
        MouseArea { anchors.fill: parent; z: -1; acceptedButtons: Qt.AllButtons; onPressed: (e) => e.accepted = true; onWheel: (e) => e.accepted = true }
    }
    }
}
