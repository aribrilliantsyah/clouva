import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import Quickshell.Io

PanelWindow {
    id: bar
    required property var modelData
    screen: modelData

    readonly property bool onTop: Cfg.get("position") === "top"
    readonly property int mg: Cfg.get("margin")
    readonly property bool islands: Cfg.get("style") === "islands"

    anchors { top: onTop; bottom: !onTop; left: true; right: true }
    margins { top: onTop ? mg : 0; bottom: onTop ? 0 : mg; left: mg; right: mg }
    implicitHeight: Cfg.get("height")
    exclusiveZone: -1   // overlay the thin Plasma panel strip, which reserves the space (desktop icons + windows avoid it)
    color: "transparent"
    WlrLayershell.namespace: "clouva-bar"

    // solid bar background (tinted to the touching window when dynamic)
    Rectangle {
        anchors.fill: parent
        visible: !bar.islands && (Cfg.get("opacity") > 0 || BarTint.lit)
        color: BarTint.lit ? BarTint.color : Theme.alpha(Theme.container, Cfg.get("opacity"))
        Behavior on color { ColorAnimation { duration: 180 } }
        radius: Math.min(Cfg.get("radius"), height / 2)
        Rectangle {   // hairline toward the content
            visible: Cfg.get("radius") === 0 && bar.mg === 0 && Cfg.get("opacity") > 0.5
            anchors.left: parent.left; anchors.right: parent.right
            anchors.bottom: bar.onTop ? parent.bottom : undefined
            anchors.top: bar.onTop ? undefined : parent.top
            height: 1; color: Theme.outline
        }
    }

    component Region: Rectangle {
        id: reg
        property string region
        property alias spacing: lay.spacing
        readonly property var ids: Cfg.visibleIn(region)
        implicitHeight: Cfg.get("height")
        height: parent.height
        color: bar.islands ? Theme.alpha(Theme.container, Cfg.get("opacity")) : "transparent"
        radius: bar.islands ? Math.min(Cfg.get("radius") > 0 ? Cfg.get("radius") : 100, height / 2) : 0
        border.width: bar.islands ? 1 : 0; border.color: Theme.outline
        implicitWidth: lay.implicitWidth + (bar.islands ? 12 : 0)
        width: implicitWidth
        visible: ids.length > 0
        function itemFor(id) { for (let i = 0; i < rep.count; i++) { const l = rep.itemAt(i); if (l && l.modelData === id) return l.item } return null }
        RowLayout {
            id: lay
            anchors.centerIn: parent
            spacing: Cfg.get("spacing")
            Repeater {
                id: rep
                model: reg.ids
                delegate: Loader {
                    required property string modelData
                    Layout.alignment: Qt.AlignVCenter
                    Component.onCompleted: {
                        const m = modelData
                        if (m === "cpu" || m === "ram" || m === "net" || m === "temp") setSource("ModStat.qml", { kind: m })
                        else setSource({ stats: "ModStats.qml", hub: "ModHub.qml", clock: "ModClock.qml", weather: "ModWeather.qml", tray: "ModTray.qml", notif: "ModNotif.qml", clip: "ModClip.qml", quick: "ModQuick.qml", jobs: "ModJobs.qml" }[m])
                    }
                    visible: item ? item.want !== false : false
                }
            }
        }
    }

    Region { id: left; region: "left"; anchors.left: parent.left; anchors.leftMargin: bar.islands ? 0 : Cfg.get("edge") }
    Region { id: center; region: "center"; anchors.horizontalCenter: parent.horizontalCenter }
    Region { id: right; region: "right"; anchors.right: parent.right; anchors.rightMargin: bar.islands ? 0 : Cfg.get("edge") }

    // test hook: quickshell ipc call bar click <module id>  (same path as a real click)
    IpcHandler {
        target: "bar" + bar.screen.name
        function click(id: string): void {
            const it = left.itemFor(id) || center.itemFor(id) || right.itemFor(id)
            if (it) it.clicked(null)
        }
    }

    // ---- popups
    PopupHost { name: "clock"; bar: bar; ClockPopup {} }
    PopupHost { name: "weather"; bar: bar; WeatherPopup {} }
    PopupHost { name: "sys"; bar: bar; SysPopup {} }
    PopupHost { name: "notif"; bar: bar; NotifPopup {} }
    PopupHost { name: "jobs"; bar: bar; JobsPopup {} }
    PopupHost { name: "clip"; bar: bar; ClipPopup {} }
    PopupHost { name: "quick"; bar: bar; QuickPopup {} }
    PopupHost { name: "tray"; bar: bar; TrayPopup {} }
    PopupHost { name: "traymenu"; bar: bar; TrayMenu {} }
}
