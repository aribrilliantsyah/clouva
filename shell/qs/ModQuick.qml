import QtQuick
import QtQuick.Layouts
import Quickshell.Services.Pipewire
import Quickshell.Services.UPower
import Quickshell.Networking
import Quickshell.Bluetooth
Module {
    id: m
    active: Ui.popup === "quick"
    PwObjectTracker { objects: [Pipewire.defaultAudioSink] }
    readonly property var sink: Pipewire.defaultAudioSink
    readonly property var bat: UPower.displayDevice
    readonly property bool hasBat: bat && bat.ready && bat.isPresent && bat.isLaptopBattery
    readonly property real sz: Cfg.get("iconSize")
    Icon { name: Networking.wifiEnabled ? "network-wireless-signal-good-symbolic" : "network-wireless-disabled-symbolic"; size: m.sz; color: m.fg }
    Icon { visible: Vpn.connected; src: Qt.resolvedUrl("glyphs/lock.svg"); size: m.sz - 2; color: m.fg }
    Icon { visible: Bluetooth.defaultAdapter && Bluetooth.defaultAdapter.enabled; name: "bluetooth-active-symbolic"; size: m.sz; color: m.fg }
    Icon { name: m.sink && m.sink.audio && (m.sink.audio.muted || m.sink.audio.volume === 0) ? "audio-volume-muted-symbolic" : "audio-volume-high-symbolic"; size: m.sz; color: m.fg }
    RowLayout {
        visible: m.hasBat; spacing: 3
        Icon { name: m.bat ? m.bat.iconName : ""; size: m.sz; color: m.fg }
        Txt { text: m.bat ? Math.round(m.bat.percentage * (m.bat.percentage <= 1 ? 100 : 1)) + "%" : ""; color: m.fg; font.pixelSize: Cfg.get("fontSize") - 1 }
    }
    onClicked: (e) => { Ui.toggle("quick", m) }
}
