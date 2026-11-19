import QtQuick
import Quickshell
import Quickshell.Wayland

// Pop-up notification stack, top (or bottom) corner, below/above the bar.
PanelWindow {
    id: w
    required property var modelData
    screen: modelData
    readonly property bool onTop: Cfg.get("position") === "top"
    readonly property string pos: Cfg.get("toastPosition")
    visible: Notifs.toasts.length > 0 && modelData.name === Quickshell.screens[0].name
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.namespace: "clouva-toasts"
    WlrLayershell.layer: WlrLayer.Overlay
    anchors { top: onTop; bottom: !onTop; left: pos === "left"; right: pos === "right" }
    margins { top: Cfg.get("height") + Cfg.get("margin") + 10; bottom: Cfg.get("height") + Cfg.get("margin") + 10; left: 0; right: 0 }
    implicitWidth: 360 + 24
    implicitHeight: stack.height + 24
    mask: Region { item: stack }

    Column {
        id: stack
        anchors.horizontalCenter: parent.horizontalCenter
        y: 12
        spacing: 10
        Repeater {
            // ScriptModel diffs by identity: removing/adding one toast keeps the other cards (no rebuild,
            // so they don't replay their slide-in and flicker). A plain JS-array model rebuilds every delegate.
            model: ScriptModel { values: Notifs.toasts }
            delegate: Item {
                id: slot
                required property var modelData
                readonly property bool fromRight: w.pos !== "left"
                readonly property real away: (360 + 40) * (fromRight ? 1 : -1)
                property bool leaving: false
                width: 360
                height: card.height * grow
                clip: false
                property real grow: 0

                // slide in from the screen edge (right -> left), height opens up so the stack reflows smoothly
                Component.onCompleted: enter.start()
                ParallelAnimation {
                    id: enter
                    NumberAnimation { target: slot; property: "grow"; from: 0; to: 1; duration: 260; easing.type: Easing.OutCubic }
                    NumberAnimation { target: card; property: "x"; from: slot.away; to: 0; duration: 380; easing.type: Easing.OutCubic }
                    NumberAnimation { target: card; property: "opacity"; from: 0; to: 1; duration: 220 }
                }
                // slide back out to the edge (left -> right), then collapse and drop from the model
                function dismiss() {
                    if (leaving) return
                    leaving = true
                    enter.stop()
                    exit.start()
                }
                SequentialAnimation {
                    id: exit
                    NumberAnimation { target: card; property: "x"; to: slot.away; duration: 300; easing.type: Easing.InCubic }
                    NumberAnimation { target: slot; property: "grow"; to: 0; duration: 180; easing.type: Easing.OutCubic }
                    ScriptAction { script: Notifs.removeToast(slot.modelData) }
                }
                Connections {
                    target: Notifs
                    function onToastHide(nt) { if (nt === slot.modelData) slot.dismiss() }
                }

                NotifCard {
                    id: card
                    nt: slot.modelData; toast: true
                    Timer {
                        interval: (card.nt && card.nt.expireTimeout > 0 ? card.nt.expireTimeout * 1000 : Cfg.get("toastSeconds") * 1000)
                        running: !hov.hovered && !slot.leaving && !(card.crit && card.nt.expireTimeout <= 0)
                        onTriggered: Notifs.hideToast(card.nt)
                    }
                    HoverHandler { id: hov }
                    TapHandler { onTapped: { if (card.nt.actions.length > 0 && card.nt.actions[0].identifier === "default") card.nt.actions[0].invoke(); Notifs.hideToast(card.nt) } }
                }
            }
        }
    }
}
