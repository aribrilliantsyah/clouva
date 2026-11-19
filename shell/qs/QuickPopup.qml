import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Services.Pipewire
import Quickshell.Services.UPower
import Quickshell.Services.Mpris
import Quickshell.Networking
import Quickshell.Bluetooth

Popup {
    id: p
    contentW: 380
    property string page: ""      // "" | wifi | bt | audio
    onVisibleChanged: { if (visible) { page = ""; Sys.refresh(); Vpn.refresh() } }
    Connections { target: Ui; function onPopupChanged() { if (Ui.popup === "quick") { p.page = ""; Sys.refresh() } } }

    PwObjectTracker { objects: [Pipewire.defaultAudioSink, Pipewire.defaultAudioSource] }
    readonly property var sink: Pipewire.defaultAudioSink
    readonly property var bat: UPower.displayDevice
    readonly property bool hasBat: bat && bat.ready && bat.isPresent && bat.isLaptopBattery
    readonly property var bt: Bluetooth.defaultAdapter
    readonly property var wifiDev: {
        const d = Networking.devices.values
        for (let i = 0; i < d.length; i++) if (d[i].type === DeviceType.Wifi) return d[i]
        return null
    }
    readonly property var wifiActive: {
        if (!wifiDev) return null
        const n = wifiDev.networks.values
        for (let i = 0; i < n.length; i++) if (n[i].connected) return n[i]
        return null
    }
    readonly property var players: Mpris.players.values
    readonly property var player: players.length ? players[0] : null
    property int profile: PowerProfiles.profile

    component Back: Rectangle {
        id: b
        property string title
        width: p.contentW; height: 40
        color: "transparent"
        Rectangle { width: 36; height: 36; radius: 18; anchors.verticalCenter: parent.verticalCenter; color: bm.containsMouse ? Theme.containerHighest : "transparent"
            Icon { anchors.centerIn: parent; name: "go-previous-symbolic"; size: 16 }
            MouseArea { id: bm; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: p.page = "" } }
        Txt { x: 46; anchors.verticalCenter: parent.verticalCenter; text: b.title; font.pixelSize: 17; font.weight: Font.Medium }
    }

    // ---------- main page
    Column {
        width: p.contentW; spacing: 10
        visible: p.page === ""
        // header: battery + actions
        RowLayout {
            width: parent.width; spacing: 6
            Rectangle {
                visible: p.hasBat; Layout.preferredHeight: 36; Layout.preferredWidth: bt1.implicitWidth + 34; radius: 18; color: Theme.containerHigh
                Row { anchors.centerIn: parent; spacing: 6
                    Icon { name: p.bat ? p.bat.iconName : ""; size: 16; anchors.verticalCenter: parent.verticalCenter }
                    Txt { id: bt1; anchors.verticalCenter: parent.verticalCenter; text: p.bat ? Math.round(p.bat.percentage * (p.bat.percentage <= 1 ? 100 : 1)) + "%" : "" } }
            }
            Item { Layout.fillWidth: true }
            Repeater {
                model: [
                    { i: "system-lock-screen-symbolic", a: "lock" },
                    { i: "preferences-system-symbolic", a: "settings" },
                    { i: "system-shutdown-symbolic", a: "power" }]
                delegate: Rectangle {
                    required property var modelData
                    Layout.preferredWidth: 36; Layout.preferredHeight: 36; radius: 18
                    color: hm.containsMouse ? Theme.containerHighest : Theme.containerHigh
                    Icon { anchors.centerIn: parent; name: modelData.i; size: 17 }
                    MouseArea { id: hm; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                        onClicked: { Ui.close(); if (modelData.a === "lock") Sys.lock(); else if (modelData.a === "power") Sys.powerMenu(); else Ui.settingsOpen = true } }
                }
            }
        }
        // tiles
        GridLayout {
            width: parent.width; columns: 2; columnSpacing: 8; rowSpacing: 8
            Tile {
                Layout.fillWidth: true; split: true; chevron: true
                icon: Networking.wifiEnabled ? "network-wireless-signal-good-symbolic" : "network-wireless-disabled-symbolic"
                label: "Wi-Fi"; sublabel: !Networking.wifiEnabled ? "Off" : (p.wifiActive ? p.wifiActive.name : "Not connected")
                active: Networking.wifiEnabled
                onToggled: Networking.wifiEnabled = !Networking.wifiEnabled
                onOpened: { p.page = "wifi"; if (p.wifiDev) p.wifiDev.scannerEnabled = true }
            }
            Tile {
                Layout.fillWidth: true; split: true; chevron: true
                icon: p.bt && p.bt.enabled ? "bluetooth-active-symbolic" : "bluetooth-disabled-symbolic"
                label: "Bluetooth"
                sublabel: !p.bt ? "Unavailable" : !p.bt.enabled ? "Off" : (function () { const d = p.bt.devices.values.filter(x => x.connected); return d.length ? d[0].name : "On" })()
                active: p.bt ? p.bt.enabled : false
                onToggled: if (p.bt) p.bt.enabled = !p.bt.enabled
                onOpened: { p.page = "bt"; if (p.bt && p.bt.enabled) p.bt.discovering = true }
            }
            Tile {
                Layout.fillWidth: true; split: true; chevron: true
                visible: Vpn.available
                Layout.preferredHeight: Vpn.available ? 56 : 0
                src: Vpn.connected ? Qt.resolvedUrl("glyphs/lock.svg") : ""
                icon: "network-vpn-symbolic"
                label: "VPN"
                sublabel: Vpn.busy !== "" ? "Connecting…" : Vpn.connected ? Vpn.activeName : (Vpn.profiles.length === 1 ? Vpn.profiles[0].name : "Off")
                active: Vpn.connected
                onToggled: if (Vpn.busy === "") Vpn.toggleDefault()
                onOpened: p.page = "vpn"
            }
            Tile {
                Layout.fillWidth: true
                icon: Theme.dark ? "weather-clear-night-symbolic" : "weather-clear-symbolic"
                label: "Dark mode"; sublabel: Theme.dark ? "On" : "Off"; active: Theme.dark
                onToggled: Sys.setDark(!Theme.dark)
            }
            Tile {
                Layout.fillWidth: true
                icon: "night-light-symbolic"; label: "Night light"; sublabel: Sys.nightLight ? "On" : "Off"; active: Sys.nightLight
                onToggled: Sys.toggleNight()
            }
            Tile {
                Layout.fillWidth: true
                src: Qt.resolvedUrl(Notifs.dnd ? "glyphs/bell-off.svg" : "glyphs/bell.svg")
                label: "Do not disturb"; sublabel: Notifs.dnd ? "On" : "Off"; active: Notifs.dnd
                onToggled: Notifs.dnd = !Notifs.dnd
            }
            Tile {
                Layout.fillWidth: true
                icon: Sys.caffeine ? "caffeine-cup-full-symbolic" : "caffeine-cup-empty-symbolic"
                label: "Caffeine"; sublabel: Sys.caffeine ? "Awake" : "Off"; active: Sys.caffeine
                onToggled: Sys.toggleCaffeine()
            }
            Tile {
                Layout.fillWidth: true
                icon: "power-profile-" + (p.profile === PowerProfile.PowerSaver ? "power-saver" : p.profile === PowerProfile.Performance ? "performance" : "balanced") + "-symbolic"
                label: p.profile === PowerProfile.PowerSaver ? "Power saver" : p.profile === PowerProfile.Performance ? "Performance" : "Balanced"
                sublabel: "Power mode"; active: p.profile !== PowerProfile.Balanced
                onToggled: PowerProfiles.profile = p.profile === PowerProfile.Balanced ? (PowerProfiles.hasPerformanceProfile ? PowerProfile.Performance : PowerProfile.PowerSaver)
                                                : p.profile === PowerProfile.Performance ? PowerProfile.PowerSaver : PowerProfile.Balanced
            }
            Tile {
                Layout.fillWidth: true
                icon: "accessories-screenshot-symbolic"; label: "Screenshot"; sublabel: "Spectacle"
                onToggled: { Ui.close(); Sys.open("sleep 0.4; spectacle -r") }
            }
        }
        // sliders
        Slide {
            width: parent.width; big: true; icon: "display-brightness-symbolic"
            value: Sys.brightness * 100; onMoved: (v) => Sys.setBrightness(v / 100)
        }
        RowLayout {
            width: parent.width; spacing: 8
            Slide {
                Layout.fillWidth: true; big: true
                icon: p.sink && p.sink.audio && (p.sink.audio.muted || p.sink.audio.volume === 0) ? "audio-volume-muted-symbolic" : "audio-volume-high-symbolic"
                value: p.sink && p.sink.audio ? p.sink.audio.volume * 100 : 0
                onMoved: (v) => { if (p.sink && p.sink.audio) { p.sink.audio.muted = false; p.sink.audio.volume = v / 100 } }
            }
            Rectangle { Layout.preferredWidth: 44; Layout.preferredHeight: 44; radius: 22; color: am.containsMouse ? Theme.containerHighest : Theme.containerHigh
                Icon { anchors.centerIn: parent; name: "go-next-symbolic"; size: 16 }
                MouseArea { id: am; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: p.page = "audio" } }
        }
        // media
        Rectangle {
            visible: p.player !== null && p.player.trackTitle !== ""
            width: parent.width; height: 76; radius: 22; color: Theme.containerHigh
            RowLayout {
                anchors.fill: parent; anchors.margins: 12; spacing: 12
                Rectangle { Layout.preferredWidth: 52; Layout.preferredHeight: 52; radius: 14; color: Theme.containerHighest; clip: true
                    Image { anchors.fill: parent; source: p.player ? p.player.trackArtUrl : ""; fillMode: Image.PreserveAspectCrop; asynchronous: true } }
                ColumnLayout { Layout.fillWidth: true; spacing: 0
                    Txt { text: p.player ? p.player.trackTitle : ""; font.weight: Font.DemiBold; Layout.fillWidth: true }
                    Txt { text: p.player ? p.player.trackArtist : ""; variant: true; font.pixelSize: 12; Layout.fillWidth: true } }
                Repeater {
                    model: [{ i: "media-skip-backward-symbolic", a: 0 }, { i: "media-playback-start-symbolic", a: 1 }, { i: "media-skip-forward-symbolic", a: 2 }]
                    delegate: Rectangle {
                        required property var modelData
                        Layout.preferredWidth: 34; Layout.preferredHeight: 34; radius: 17
                        color: modelData.a === 1 ? Theme.primary : (mm.containsMouse ? Theme.containerHighest : "transparent")
                        Icon { anchors.centerIn: parent; size: 16; color: modelData.a === 1 ? Theme.fgOnPrimary : Theme.fg
                            name: modelData.a === 1 ? (p.player && p.player.isPlaying ? "media-playback-pause-symbolic" : "media-playback-start-symbolic") : modelData.i }
                        MouseArea { id: mm; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                            onClicked: { if (!p.player) return; if (modelData.a === 0) p.player.previous(); else if (modelData.a === 2) p.player.next(); else p.player.togglePlaying() } }
                    }
                }
            }
        }
    }

    // ---------- VPN page
    Column {
        width: p.contentW; spacing: 6
        visible: p.page === "vpn"
        Back { title: "VPN" }
        Repeater {
            model: Vpn.profiles
            delegate: Row2 {
                required property var modelData
                width: p.contentW
                icon: Vpn.isActive(modelData.name) ? "emblem-locked-symbolic" : "network-vpn-symbolic"
                title: modelData.name
                sub: Vpn.busy === modelData.name ? "Working…" : Vpn.isActive(modelData.name) ? "Connected" : "Tap to connect"
                on: Vpn.isActive(modelData.name)
                onClicked: if (Vpn.busy === "") Vpn.toggle(modelData.name)
            }
        }
        Chip { text: "VPN settings"; onClicked: { Ui.close(); Sys.open("kcmshell6 kcm_networkmanagement") } }
    }

    // ---------- Wi-Fi page
    Column {
        width: p.contentW; spacing: 6
        visible: p.page === "wifi"
        Back { title: "Wi-Fi" }
        Row { spacing: 8
            Chip { text: Networking.wifiEnabled ? "Turn off" : "Turn on"; onClicked: Networking.wifiEnabled = !Networking.wifiEnabled }
            Chip { text: "Network settings"; onClicked: { Ui.close(); Sys.open("kcmshell6 kcm_networkmanagement") } } }
        Flickable {
            width: parent.width; height: Math.min(380, wl.implicitHeight); contentHeight: wl.implicitHeight; clip: true; boundsBehavior: Flickable.StopAtBounds
            Column {
                id: wl; width: parent.width; spacing: 2
                property real implicitHeight: childrenRect.height
                Repeater {
                    model: p.wifiDev ? p.wifiDev.networks : null
                    delegate: Column {
                        id: wn
                        required property var modelData
                        property bool askPass: false
                        width: wl.width
                        Row2 {
                            width: parent.width
                            icon: "network-wireless-signal-" + (modelData.signalStrength > 0.75 ? "excellent" : modelData.signalStrength > 0.5 ? "good" : modelData.signalStrength > 0.25 ? "ok" : "weak") + "-symbolic"
                            title: modelData.name; on: modelData.connected
                            sub: modelData.connected ? "Connected" : modelData.known ? "Saved" : (modelData.security === WifiSecurityType.Open ? "Open" : "Secured")
                            onClicked: {
                                if (modelData.connected) modelData.disconnect()
                                else if (modelData.known || modelData.security === WifiSecurityType.Open) modelData.connect()
                                else wn.askPass = !wn.askPass
                            }
                        }
                        Rectangle {
                            visible: wn.askPass; width: parent.width; height: 44; radius: 22; color: Theme.containerHighest
                            TextInput { id: pw; anchors.fill: parent; anchors.leftMargin: 16; anchors.rightMargin: 70; verticalAlignment: TextInput.AlignVCenter
                                echoMode: TextInput.Password; color: Theme.fg; font.family: Theme.font; font.pixelSize: 13; clip: true; focus: wn.askPass
                                onAccepted: { modelData.connectWithPsk(text); wn.askPass = false; text = "" }
                                Txt { visible: !parent.text; text: "Password"; variant: true; anchors.verticalCenter: parent.verticalCenter } }
                            Chip { anchors.right: parent.right; anchors.rightMargin: 6; anchors.verticalCenter: parent.verticalCenter; text: "Join"; on: true
                                onClicked: { modelData.connectWithPsk(pw.text); wn.askPass = false; pw.text = "" } }
                        }
                    }
                }
            }
        }
    }

    // ---------- Bluetooth page
    Column {
        width: p.contentW; spacing: 6
        visible: p.page === "bt"
        Back { title: "Bluetooth" }
        Row { spacing: 8
            Chip { text: p.bt && p.bt.enabled ? "Turn off" : "Turn on"; onClicked: if (p.bt) p.bt.enabled = !p.bt.enabled }
            Chip { text: p.bt && p.bt.discovering ? "Scanning…" : "Scan"; on: p.bt && p.bt.discovering; onClicked: if (p.bt) p.bt.discovering = !p.bt.discovering } }
        Flickable {
            width: parent.width; height: Math.min(380, bl.implicitHeight); contentHeight: bl.implicitHeight; clip: true; boundsBehavior: Flickable.StopAtBounds
            Column {
                id: bl; width: parent.width; spacing: 2
                property real implicitHeight: childrenRect.height
                Repeater {
                    model: p.bt ? p.bt.devices : null
                    delegate: Row2 {
                        required property var modelData
                        width: bl.width
                        visible: modelData.name !== "" && (modelData.paired || modelData.connected || (p.bt && p.bt.discovering))
                        height: visible ? 48 : 0
                        icon: (modelData.icon !== "" ? modelData.icon : "bluetooth-active") + "-symbolic"
                        title: modelData.name; on: modelData.connected
                        sub: modelData.connected ? "Connected" + (modelData.batteryAvailable ? " · " + Math.round(modelData.battery * 100) + "%" : "") : modelData.paired ? "Paired" : "Available"
                        onClicked: { if (modelData.connected) modelData.disconnect(); else if (modelData.paired) modelData.connect(); else modelData.pair() }
                    }
                }
            }
        }
    }

    // ---------- Audio page
    Column {
        width: p.contentW; spacing: 6
        visible: p.page === "audio"
        Back { title: "Sound output" }
        Repeater {
            model: Pipewire.nodes
            delegate: Row2 {
                required property var modelData
                width: p.contentW
                visible: modelData.isSink && !modelData.isStream && modelData.type !== undefined
                height: visible ? 48 : 0
                icon: "audio-speakers-symbolic"
                title: modelData.nickname !== "" ? modelData.nickname : modelData.description
                on: p.sink && modelData.id === p.sink.id
                onClicked: Pipewire.preferredDefaultAudioSink = modelData
            }
        }
        Chip { text: "Sound settings"; onClicked: { Ui.close(); Sys.open("kcmshell6 kcm_pulseaudio") } }
    }
}
