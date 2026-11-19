import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Services.SystemTray

// Single chevron button; the actual tray icons live in the "tray" popup.
Module {
    id: m
    active: Ui.popup === "tray"
    readonly property int n: SystemTray.items.values.filter(i => i.status !== Status.Passive).length
    want: SystemTray.items.values.length > 0
    Icon { name: "pan-down-symbolic"; size: Cfg.get("iconSize"); color: m.fg
           rotation: m.active ? 180 : 0; Behavior on rotation { NumberAnimation { duration: 160 } } }
    Txt { text: m.n; color: m.fg; font.pixelSize: Cfg.get("fontSize") - 2; visible: m.n > 0 }
    onClicked: Ui.toggle("tray", m)
}
