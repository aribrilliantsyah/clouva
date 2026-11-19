// clouva-themefade overlay: frozen "old" frame on the Overlay layer (above panels), click-through,
// then revealed by crossfade (fade) or growing circular hole (circle).
import QtQuick
import QtQuick.Window
import QtQuick.Effects
import org.kde.layershell as LayerShell

Window {
    id: win
    // mapped immediately but fully transparent: KWin's open-window animation (scale+fade from the
    // centre) plays on an invisible surface; the frozen frame is only shown afterwards.
    visible: true
    color: "transparent"
    flags: Qt.FramelessWindowHint | Qt.WindowStaysOnTopHint | Qt.WindowTransparentForInput
           | Qt.WindowDoesNotAcceptFocus | Qt.NoDropShadowWindowHint
    title: "clouva-themefade"
    screen: {
        const ss = Qt.application.screens
        for (let i = 0; i < ss.length; ++i) if (ss[i].name === bridge.output) return ss[i]
        return Qt.application.screens[0]
    }
    x: screen.virtualX; y: screen.virtualY
    width: screen.width; height: screen.height

    LayerShell.Window.scope: "clouva-themefade"
    LayerShell.Window.layer: LayerShell.Window.LayerOverlay
    LayerShell.Window.anchors: LayerShell.Window.AnchorTop | LayerShell.Window.AnchorBottom
                               | LayerShell.Window.AnchorLeft | LayerShell.Window.AnchorRight
    LayerShell.Window.exclusionZone: -1
    LayerShell.Window.keyboardInteractivity: LayerShell.Window.KeyboardInteractivityNone

    readonly property bool circle: bridge.mode === "circle"
    property int frames: 0
    property bool announced: false

    readonly property bool shown: bridge.image !== ""
    onShownChanged: if (shown) startWorking()
    onFrameSwapped: {
        if (!shown) return
        frames++
        if (!announced && frames >= 2 && old.status === Image.Ready) {
            announced = true
            readyTimer.start()
        }
    }
    // give the compositor a couple of frames to map the surface before the command starts
    Timer { id: readyTimer; interval: 140; onTriggered: bridge.overlayReady() }

    Connections {
        target: bridge
        function onRevealRequested() { scrimIn.stop(); workingIn.stop(); blurIn.stop(); satIn.stop(); cBlurIn.stop(); cSatIn.stop(); reveal.start() }
    }

    Item {
        anchors.fill: parent
        visible: win.shown

        Image {
            id: old
            anchors.fill: parent
            source: bridge.image
            cache: false
            asynchronous: false
            fillMode: Image.Stretch
            smooth: true
            mipmap: false
            visible: false            // fade: rendered through blurView below
            layer.enabled: !win.circle
        }
        // fade mode: frozen frame that blurs in while Plasma re-themes, then dissolves away
        MultiEffect {
            id: blurView
            anchors.fill: parent
            visible: !win.circle
            source: old
            autoPaddingEnabled: false
            blurEnabled: true
            blurMax: 64
            blur: 0
            saturation: 0
            brightness: 0
            NumberAnimation on blur { id: blurIn; running: false; to: 1.0; duration: 220; easing.type: Easing.OutQuad }
            NumberAnimation on saturation { id: satIn; running: false; to: -0.15; duration: 220; easing.type: Easing.OutQuad }
        }

        // circle mode: old frame minus a growing disc
        Image {
            id: oldSrc
            anchors.fill: parent
            source: win.circle ? bridge.image : ""
            cache: false
            asynchronous: false
            fillMode: Image.Stretch
            visible: false
            layer.enabled: win.circle
        }
        Item {
            id: maskItem
            anchors.fill: parent
            visible: false
            layer.enabled: win.circle
            Rectangle {
                id: disc
                property real r: 0
                x: bridge.originX - r; y: bridge.originY - r
                width: r * 2; height: r * 2; radius: r
                color: "white"
            }
        }
        MultiEffect {
            id: circleView
            anchors.fill: parent
            visible: win.circle
            source: oldSrc
            autoPaddingEnabled: false
            blurEnabled: true
            blurMax: 64
            blur: 0
            saturation: 0
            // frozen frame blurs while the theme loads; the growing disc then sweeps the blur away
            NumberAnimation on blur { id: cBlurIn; running: false; to: 1.0; duration: 220; easing.type: Easing.OutQuad }
            NumberAnimation on saturation { id: cSatIn; running: false; to: -0.15; duration: 220; easing.type: Easing.OutQuad }
            maskEnabled: true
            maskSource: maskItem
            maskInverted: true
            maskThresholdMin: 0.5
            maskSpreadAtMin: 0.12
        }
    }

    // ---- "working" feedback: the frozen frame gently dims and a small spinner pill fades in,
    // so the ~1.5 s while Plasma re-themes reads as progress, not as a hang.
    Rectangle {
        id: scrim
        anchors.fill: parent
        color: "black"
        opacity: 0
        NumberAnimation on opacity { id: scrimIn; running: false; to: 0.10; duration: 220; easing.type: Easing.OutQuad }
    }
    Rectangle {
        id: pill
        width: 300; height: 76; radius: 28
        anchors.horizontalCenter: parent.horizontalCenter
        y: parent.height - height - 120 + (1 - opacity) * 14
        color: "#f0202124"
        border.color: "#33ffffff"; border.width: 1
        opacity: 0
        Text {
            id: label
            anchors.left: parent.left; anchors.leftMargin: 24
            anchors.top: parent.top; anchors.topMargin: 15
            text: bridge.label
            color: "white"; font.pixelSize: 14; font.weight: Font.Medium
        }
        Text {
            anchors.right: parent.right; anchors.rightMargin: 24
            anchors.verticalCenter: label.verticalCenter
            text: Math.round(bridge.progress * 100) + "%"
            color: "#b3ffffff"; font.pixelSize: 13
        }
        Rectangle {
            id: track
            anchors.left: parent.left; anchors.right: parent.right
            anchors.leftMargin: 24; anchors.rightMargin: 24
            anchors.bottom: parent.bottom; anchors.bottomMargin: 18
            height: 8; radius: 4
            color: "#33ffffff"
            Rectangle {
                height: parent.height; radius: 4
                width: parent.width * bridge.progress
                color: "#a8c7fa"
                Behavior on width { NumberAnimation { duration: 120; easing.type: Easing.OutQuad } }
            }
        }
    }
    // appears only if the change takes noticeably long, then stays until the reveal
    SequentialAnimation {
        id: workingIn
        PauseAnimation { duration: 180 }
        NumberAnimation { target: pill; property: "opacity"; to: 1; duration: 260; easing.type: Easing.OutCubic }
    }
    // blur starts from the first mapped frame (not at QML load) so nothing is already blurred when it appears
    function startWorking() { blurIn.start(); satIn.start(); cBlurIn.start(); cSatIn.start(); scrimIn.start(); workingIn.start() }

    readonly property real maxR: {
        const ox = bridge.originX, oy = bridge.originY
        const dx = Math.max(ox, width - ox), dy = Math.max(oy, height - oy)
        return Math.sqrt(dx * dx + dy * dy) + 4
    }

    SequentialAnimation {
        id: reveal
        ParallelAnimation {
            NumberAnimation { target: pill; property: "opacity"; to: 0; duration: 160; easing.type: Easing.InQuad }
            NumberAnimation { target: scrim; property: "opacity"; to: 0; duration: bridge.duration; easing.type: Easing.InOutCubic }
            NumberAnimation { target: blurView; property: "opacity"; to: win.circle ? 1 : 0
                              duration: bridge.duration; easing.type: Easing.InOutCubic }
            NumberAnimation { target: disc; property: "r"; to: win.circle ? win.maxR : 0
                              duration: bridge.duration; easing.type: Easing.InOutCubic }
        }
        ScriptAction { script: bridge.revealFinished() }
    }
}
