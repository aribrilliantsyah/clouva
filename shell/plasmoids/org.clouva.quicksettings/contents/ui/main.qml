import QtQuick
import QtQuick.Layouts
import QtQuick.Controls as QQC2
import org.kde.plasma.plasmoid
import org.kde.plasma.core as PlasmaCore
import org.kde.plasma.components as PlasmaComponents
import org.kde.plasma.plasma5support as P5S
import org.kde.kirigami as Kirigami
import org.kde.kitemmodels as KItemModels
import org.kde.plasma.networkmanagement as PlasmaNM
import org.kde.bluezqt as BluezQt
import org.kde.notificationmanager as NotificationManager
import org.kde.plasma.private.volume as Vol
import org.kde.plasma.private.battery as Battery
import org.kde.plasma.private.brightnesscontrolplugin as BC
import org.kde.plasma.workspace.dbus as DBus
import org.kde.plasma.workspace.keyboardlayout as KbLayout

PlasmoidItem {
    id: root

    M3 { id: m3 }

    preferredRepresentation: compactRepresentation
    Plasmoid.backgroundHints: PlasmaCore.Types.NoBackground
    toolTipMainText: i18n("Quick Settings")
    toolTipSubText: (net.wifiOn ? net.ssid : i18n("Wi-Fi off")) + (bat.hasBatteries ? "  ·  " + bat.percent + "%" : "")

    // ------------------------------------------------------------------ backends
    P5S.DataSource {
        id: exec
        engine: "executable"
        connectedSources: []
        onNewData: (src) => disconnectSource(src)
        function run(cmd) { connectSource(cmd) }
    }

    QtObject {
        id: net
        property var status: PlasmaNM.NetworkStatus {}
        property var icon: PlasmaNM.ConnectionIcon {}
        property var handler: PlasmaNM.Handler {}
        property var enabledC: PlasmaNM.EnabledConnections {}
        property var devices: PlasmaNM.AvailableDevices {}
        readonly property bool hasWifi: devices.wirelessDeviceAvailable
        readonly property bool wifiOn: enabledC.wirelessEnabled && enabledC.wirelessHwEnabled
                                       && !PlasmaNM.Configuration.airplaneModeEnabled
        readonly property string ssid: {
            const s = status.activeConnections || ""
            if (!s || s === "Disconnected") return wifiOn ? i18n("Not connected") : i18n("Off")
            const first = s.split("\n")[0]
            const parts = first.split(":")
            const name = (parts[1] || "").trim().split(" ").slice(2).join(" ")
            return name || i18n("Connected")
        }
        function toggle() { handler.enableWireless(!enabledC.wirelessEnabled) }
        function scan() { if (wifiOn) handler.requestScan() }
    }
    // visible networks, sorted like the Plasma applet (active first, then signal)
    PlasmaNM.AppletProxyModel { id: nmList; sourceModel: PlasmaNM.NetworkModel {} }
    BluezQt.DevicesModel { id: btList }
    Timer { id: wifiScan; interval: 10000; repeat: true; triggeredOnStart: true
            running: root.expanded && root.page === "wifi"; onTriggered: net.scan() }

    QtObject {
        id: bt
        readonly property var mgr: BluezQt.Manager
        readonly property bool present: mgr.adapters.length > 0
        readonly property bool on: present && mgr.bluetoothOperational && !mgr.bluetoothBlocked
        readonly property string text: {
            if (!present) return i18n("Unavailable")
            if (!on) return i18n("Off")
            for (let i = 0; i < mgr.devices.length; ++i)
                if (mgr.devices[i].connected) return mgr.devices[i].name
            return i18n("On")
        }
        function toggle() {
            const enable = !on
            mgr.bluetoothBlocked = !enable
            for (let i = 0; i < mgr.adapters.length; ++i) mgr.adapters[i].powered = enable
        }
        readonly property var adapter: mgr.usableAdapter
        readonly property bool discovering: adapter ? adapter.discovering : false
        function discover(on_) {
            if (!adapter) return
            if (on_ && !adapter.discovering) adapter.startDiscovery()
            if (!on_ && adapter.discovering) adapter.stopDiscovery()
        }
    }
    readonly property bool btPageOpen: root.expanded && root.page === "bt" && bt.on
    onBtPageOpenChanged: bt.discover(btPageOpen)

    // detail page inside the panel: "" | "wifi" | "bt"
    property string page: ""
    onExpandedChanged: if (!expanded) page = ""

    // Dark theme = whole look-and-feel (colors + icons + GTK), keeps the day/night schedule on
    QtObject {
        id: theme
        function set(dark) {
            // clouva-themefade: screenshot overlay -> run chain -> fade to new theme (falls back to plain exec)
            const chain = "plasma-apply-lookandfeel -a org.clouva.material." + (dark ? "dark" : "light")
                        + " && kwriteconfig6 --file kdeglobals --group KDE --key AutomaticLookAndFeel true"
            exec.run("sh -c 'if command -v clouva-themefade >/dev/null; then exec clouva-themefade --mode fade -- bash -c \"" + chain
                     + "\"; else " + chain + "; fi'")
        }
    }

    NotificationManager.Settings { id: notifSettings }
    QtObject {
        id: dnd
        readonly property bool on: {
            const until = notifSettings.notificationsInhibitedUntil
            let r = false
            if (until && !isNaN(until.getTime())) r = Date.now() < until.getTime()
            return r || notifSettings.notificationsInhibitedByApplication
        }
        function toggle() {
            if (on) {
                notifSettings.notificationsInhibitedUntil = undefined
                notifSettings.revokeApplicationInhibitions()
                notifSettings.screensMirrored = false
            } else {
                const d = new Date(); d.setFullYear(d.getFullYear() + 1)
                notifSettings.notificationsInhibitedUntil = d
            }
            notifSettings.save()
        }
    }

    Battery.BatteryControlModel { id: bat }


    DBus.Properties {
        id: nlProps
        busType: DBus.BusType.Session
        service: "org.kde.KWin.NightLight"
        path: "/org/kde/KWin/NightLight"
        iface: "org.kde.KWin.NightLight"
    }
    QtObject {
        id: nightLight
        readonly property bool enabled: Boolean(nlProps.properties.enabled)
        readonly property bool on: enabled && !Boolean(nlProps.properties.inhibited)
        readonly property bool daylight: Boolean(nlProps.properties.daylight)
        function toggle() {
            if (!enabled) { exec.run("kcmshell6 kcm_nightlight"); return }
            BC.NightLightInhibitor.toggleInhibition()
        }
    }

    BC.ScreenBrightnessControl { id: sb; isSilent: false }
    QtObject {
        id: bright
        property var info: null
        function update() {
            const m = sb.displays
            if (!m || m.rowCount() < 1) { info = null; return }
            const role = (n) => m.KItemModels.KRoleNames.role(n)
            const idx = m.index(0, 0)
            info = {
                name: m.data(idx, role("displayName")),
                value: m.data(idx, role("brightness")),
                max: m.data(idx, role("maxBrightness"))
            }
        }
    }
    Connections {
        target: sb.displays
        function onDataChanged() { bright.update() }
        function onModelReset() { bright.update() }
        function onRowsInserted() { bright.update() }
        function onRowsRemoved() { bright.update() }
    }
    Component.onCompleted: bright.update()

    readonly property var sink: Vol.PreferredDevice.sink
    readonly property bool sinkOk: sink && sink.name !== "auto_null"

    KbLayout.KeyboardLayout { id: kbd }

    // Caffeine: kde-inhibit (screen + sleep) held by ~/.local/bin/clouva-caffeine
    P5S.DataSource {
        id: caffSrc
        engine: "executable"
        connectedSources: root.expanded ? ["clouva-caffeine status"] : []
        interval: 2000
        onNewData: (src, data) => caffeine.on = String(data.stdout).trim() === "on"
    }
    QtObject {
        id: caffeine
        property bool on: false
        function toggle() { on = !on; exec.run("clouva-caffeine " + (on ? "on" : "off")) }
    }
    // power profile (powerprofilesctl): power-saver | balanced | performance
    P5S.DataSource {
        id: ppSrc
        engine: "executable"
        connectedSources: root.expanded ? ["powerprofilesctl get"] : []
        interval: 3000
        onNewData: (src, data) => { const v = String(data.stdout).trim(); if (v) power.profile = v }
    }
    QtObject {
        id: power
        property string profile: "balanced"
        readonly property var order: ["power-saver", "balanced", "performance"]
        readonly property string label: profile === "power-saver" ? i18n("Battery saver")
                                       : profile === "performance" ? i18n("Performance") : i18n("Balanced")
        function cycle() {
            profile = order[(order.indexOf(profile) + 1) % 3]
            exec.run("powerprofilesctl set " + profile)
        }
    }

    // ------------------------------------------------------------------ status pill
    compactRepresentation: MouseArea {
        id: pillArea
        Layout.minimumWidth: pill.implicitWidth + 4
        Layout.preferredWidth: pill.implicitWidth + 4
        Layout.maximumWidth: pill.implicitWidth + 4
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: root.expanded = !root.expanded
        onWheel: (w) => {
            if (!root.sinkOk) return
            const step = Vol.PulseAudio.NormalVolume / 20
            root.sink.volume = Math.max(0, Math.min(Vol.PulseAudio.NormalVolume,
                                         root.sink.volume + (w.angleDelta.y > 0 ? step : -step)))
        }

        Rectangle {
            id: pill
            anchors.centerIn: parent
            height: Math.min(parent.height - 4, 26)
            implicitWidth: row.implicitWidth + 24
            width: implicitWidth
            radius: height / 2
            color: root.expanded ? m3.primaryContainer
                 : (pillArea.containsMouse ? m3.alpha(m3.fgSurface, 0.08) : "transparent")
            Behavior on color { ColorAnimation { duration: 150 } }
            readonly property color fg: root.expanded ? m3.fgPrimaryContainer : m3.fgSurface

            RowLayout {
                id: row
                anchors.centerIn: parent
                spacing: 10
                MaskIcon {
                    visible: dnd.on
                    implicitWidth: 16; implicitHeight: 16
                    source: "notifications-disabled-symbolic"; isMask: true; color: pill.fg
                }
                MaskIcon {
                    // Tela wifi glyph sits low/small in its 16px box; bluetooth fills it -> balance
                    implicitWidth: 18; implicitHeight: 18
                    source: !net.wifiOn ? "network-wireless-disabled-symbolic" : (net.icon.connectionIcon || "network-wireless-signal-good-symbolic")
                    isMask: true; color: pill.fg
                }
                MaskIcon {
                    visible: bt.on
                    implicitWidth: 14; implicitHeight: 14
                    source: "bluetooth-active-symbolic"; isMask: true; color: pill.fg
                }
                MaskIcon {
                    visible: root.sinkOk && root.sink.muted
                    implicitWidth: 16; implicitHeight: 16
                    source: "audio-volume-muted-symbolic"; isMask: true; color: pill.fg
                }
                // battery: horizontal glyph with level fill + percentage
                RowLayout {
                    id: batRow
                    visible: bat.hasBatteries
                    spacing: 5
                    readonly property bool low: bat.percent <= 15 && !bat.pluggedIn
                    readonly property color tint: low ? "#d93025" : pill.fg
                    Item {
                        implicitWidth: 24; implicitHeight: 12
                        Rectangle {           // body outline
                            id: batBody
                            x: 0; y: 0; width: 21; height: 12; radius: 3.5
                            color: "transparent"
                            border.width: 1.5; border.color: m3.alpha(batRow.tint, 0.55)
                        }
                        Rectangle {           // terminal nub
                            x: 22; y: 4; width: 2; height: 4; radius: 1
                            color: m3.alpha(batRow.tint, 0.55)
                        }
                        Rectangle {           // level fill
                            x: 2.5; y: 2.5; height: 7; radius: 2
                            width: Math.max(2, 16 * Math.min(100, bat.percent) / 100)
                            color: batRow.tint
                        }
                        Canvas {        // charging bolt, cut out of the fill
                            visible: bat.pluggedIn
                            x: 6; y: 1; width: 10; height: 10
                            property color c: m3.surface
                            onCChanged: requestPaint()
                            onPaint: {
                                const g = getContext("2d"); g.reset()
                                g.fillStyle = c; g.strokeStyle = c; g.lineWidth = 1
                                g.beginPath(); g.moveTo(6, 0); g.lineTo(1.5, 5.6); g.lineTo(4.6, 5.6)
                                g.lineTo(3.6, 10); g.lineTo(8.5, 4.2); g.lineTo(5.4, 4.2); g.closePath()
                                g.fill(); g.stroke()
                            }
                        }
                    }
                    Text {
                        text: bat.percent + "%"
                        color: batRow.tint
                        font.family: m3.font; font.pixelSize: 13; font.weight: Font.Medium
                        font.features: { "tnum": 1 }
                    }
                }
            }
        }
    }

    // ------------------------------------------------------------------ panel
    fullRepresentation: Item {
        id: fullRep
        Layout.preferredWidth: 360
        Layout.minimumWidth: 360
        Layout.maximumWidth: 360

        component RoundBtn: Rectangle {
            id: rb
            property string icon
            property bool active: false
            property string tip
            signal clicked()
            implicitWidth: 36; implicitHeight: 36
            radius: 18
            color: active ? m3.primaryContainer : "transparent"
            readonly property color fg: active ? m3.fgPrimaryContainer : m3.fgSurface
            Rectangle { anchors.fill: parent; radius: 18; color: rb.fg
                        opacity: rbMa.pressed ? 0.14 : rbMa.containsMouse ? 0.08 : 0 }
            MaskIcon { anchors.centerIn: parent; width: 18; height: 18
                            source: rb.icon; isMask: true; color: rb.fg }
            MouseArea { id: rbMa; anchors.fill: parent; hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor; onClicked: rb.clicked() }
            Tip { shown: rbMa.containsMouse; text: rb.tip }
        }

        function launch(cmd) { exec.run(cmd); root.expanded = false }

        Layout.preferredHeight: (root.page === "" ? col.implicitHeight : (detail.item ? detail.item.implicitHeight : 0)) + 24
        Layout.minimumHeight: Layout.preferredHeight
        Layout.maximumHeight: Layout.preferredHeight

        // ---------------------------------------------------------- detail pages
        Loader {
            id: detail
            anchors.fill: parent
            anchors.margins: 12
            active: root.page !== ""
            visible: active
            sourceComponent: root.page === "wifi" ? wifiPage : btPage
        }

        Component {
            id: wifiPage
            DetailPage {
                title: i18n("Wi-Fi")
                subtitle: net.wifiOn ? net.ssid : i18n("Off")
                checked: net.wifiOn
                busy: net.handler.scanning
                emptyText: net.wifiOn ? i18n("Searching for networks…") : i18n("Wi-Fi is off")
                footerText: i18n("Network settings")
                onBack: root.page = ""
                onSwitched: net.toggle()
                onFooterClicked: fullRep.launch("kcmshell6 kcm_networkmanagement")
                model: net.wifiOn ? nmList : null
                delegate: ListRow {
                    required property var model
                    readonly property int st: model.ConnectionState   // 1 activating, 2 activated
                    readonly property bool secured: model.SecurityType > 0
                    shown: model.Type === PlasmaNM.Enums.Wireless && model.Signal > 0
                    icon: model.ConnectionIcon || "network-wireless-symbolic"
                    title: model.ItemUniqueName.replace(/ \((wl|en|wwan)[^)]*\)$/, "")
                    subtitle: st === PlasmaNM.Enums.Activated ? i18n("Connected")
                            : st === PlasmaNM.Enums.Activating ? i18n("Connecting…")
                            : model.Uuid ? i18n("Saved") : (secured ? i18n("Secured") : i18n("Open"))
                    active: st === PlasmaNM.Enums.Activated
                    busy: st === PlasmaNM.Enums.Activating
                    trailingIcon: active ? "network-disconnect-symbolic" : ""
                    onTrailingClicked: net.handler.deactivateConnection(model.ConnectionPath, model.DevicePath)
                    onClicked: {
                        if (active) return
                        if (model.Uuid) net.handler.activateConnection(model.ConnectionPath, model.DevicePath, model.SpecificPath)
                        else if (!secured) net.handler.addAndActivateConnection(model.DevicePath, model.SpecificPath)
                        else pw.visible = !pw.visible
                    }
                    // inline password field for new secured networks
                    RowLayout {
                        id: pw
                        visible: false
                        Layout.fillWidth: true
                        spacing: 6
                        onVisibleChanged: if (visible) pwField.forceActiveFocus()
                        Rectangle {
                            Layout.fillWidth: true; implicitHeight: 36; radius: 18
                            color: m3.containerHighest
                            QQC2.TextField {
                                id: pwField
                                anchors.fill: parent; anchors.leftMargin: 12; anchors.rightMargin: 12
                                echoMode: TextInput.Password
                                placeholderText: i18n("Password")
                                background: Item {}
                                color: m3.fgSurface
                                font.family: m3.font; font.pixelSize: 13
                                onAccepted: connectBtn.go()
                            }
                        }
                        Rectangle {
                            id: connectBtn
                            implicitWidth: cb.implicitWidth + 28; implicitHeight: 36; radius: 18
                            color: m3.primary
                            function go() {
                                if (pwField.text.length < 8) return
                                net.handler.addAndActivateConnection(model.DevicePath, model.SpecificPath, pwField.text)
                                pwField.text = ""; pw.visible = false
                            }
                            Text { id: cb; anchors.centerIn: parent; text: i18n("Connect"); color: m3.fgPrimary
                                   font.family: m3.font; font.pixelSize: 13; font.weight: Font.Medium }
                            MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: connectBtn.go() }
                        }
                    }
                }
            }
        }

        Component {
            id: btPage
            DetailPage {
                title: i18n("Bluetooth")
                subtitle: bt.on ? (bt.discovering ? i18n("Searching for devices…") : bt.text) : i18n("Off")
                checked: bt.on
                busy: bt.discovering
                emptyText: bt.on ? i18n("No devices") : i18n("Bluetooth is off")
                footerText: i18n("Bluetooth settings")
                onBack: root.page = ""
                onSwitched: bt.toggle()
                onFooterClicked: fullRep.launch("kcmshell6 kcm_bluetooth")
                model: bt.on ? btList : null
                delegate: ListRow {
                    required property var model
                    property bool working: false
                    readonly property var dev: model.Device
                    // hide nameless discovery noise
                    shown: model.Paired || model.Connected
                           || (model.Name && !/^([0-9A-F]{2}[-:]){5}[0-9A-F]{2}$/i.test(model.Name))
                    icon: (model.Icon || "preferences-system-bluetooth") + "-symbolic"
                    title: model.Name || model.Address
                    subtitle: model.Connected ? i18n("Connected") + (dev && dev.battery ? " · " + dev.battery.percentage + "%" : "")
                            : working ? i18n("Connecting…")
                            : model.Paired ? i18n("Paired") : i18n("Available")
                    active: model.Connected
                    busy: working
                    onActiveChanged: working = false
                    onClicked: {
                        if (!dev) return
                        working = !model.Connected
                        const call = model.Connected ? dev.disconnectFromDevice()
                                   : model.Paired ? dev.connectToDevice() : dev.pair()
                        if (call) call.finished.connect(() => working = false)
                    }
                }
            }
        }

        ColumnLayout {
            id: col
            anchors.fill: parent
            anchors.margins: 12
            spacing: 12
            visible: root.page === ""

            // header: big clock + date (Clouva) ...... lock / settings / power
            RowLayout {
                Layout.fillWidth: true
                Layout.leftMargin: 6
                spacing: 2
                ColumnLayout {
                    spacing: -2
                    Text {
                        id: hClock
                        text: Qt.formatTime(new Date(), "HH:mm")
                        color: m3.fgSurface
                        font.family: m3.font; font.pixelSize: 30; font.weight: Font.Normal
                        font.features: { "tnum": 1 }
                    }
                    Text {
                        id: hDate
                        text: Qt.formatDate(new Date(), "ddd, d MMM")
                        color: m3.fgSurfaceVariant
                        font.family: m3.font; font.pixelSize: 12; font.weight: Font.Medium
                    }
                    Timer { interval: 10000; running: root.expanded; repeat: true; triggeredOnStart: true
                            onTriggered: { const d = new Date(); hClock.text = Qt.formatTime(d, "HH:mm")
                                           hDate.text = Qt.formatDate(d, "ddd, d MMM") } }
                }
                Item { Layout.fillWidth: true }
                RoundBtn { icon: "system-lock-screen-symbolic"; tip: i18n("Lock")
                           onClicked: fullRep.launch("loginctl lock-session") }
                RoundBtn { icon: "preferences-system-symbolic"; tip: i18n("Settings")
                           onClicked: fullRep.launch("systemsettings") }
                RoundBtn { icon: "system-shutdown-symbolic"; tip: i18n("Power off, restart, log out")
                           onClicked: fullRep.launch("qdbus6 org.kde.LogoutPrompt /LogoutPrompt org.kde.LogoutPrompt.promptAll") }
            }

            // tiles: 2 big (Wi-Fi/Bluetooth, open detail pages) + 4-column round toggles
            GridLayout {
                Layout.fillWidth: true
                columns: 2
                columnSpacing: 8
                rowSpacing: 8

                Tile {
                    Layout.fillWidth: true; Layout.preferredWidth: 1
                    visible: net.hasWifi
                    splitClick: true
                    icon: net.wifiOn ? "network-wireless-signal-excellent-symbolic" : "network-wireless-disabled-symbolic"
                    label: i18n("Wi-Fi"); sublabel: net.ssid
                    active: net.wifiOn
                    onToggled: net.toggle()
                    onOpened: root.page = "wifi"
                    chevron: true
                }
                Tile {
                    Layout.fillWidth: true; Layout.preferredWidth: 1
                    visible: bt.present
                    splitClick: true
                    icon: bt.on ? "bluetooth-active-symbolic" : "bluetooth-disabled-symbolic"
                    label: i18n("Bluetooth"); sublabel: bt.text
                    active: bt.on
                    onToggled: bt.toggle()
                    onOpened: root.page = "bt"
                    chevron: true
                }
            }

            GridLayout {
                Layout.fillWidth: true
                columns: 4
                columnSpacing: 8
                rowSpacing: 10
                QsToggle { icon: "dark-mode-symbolic"; label: m3.dark ? i18n("Dark theme") : i18n("Light theme")
                           active: m3.dark; onClicked: theme.set(!m3.dark) }
                QsToggle { icon: dnd.on ? "notifications-disabled-symbolic" : "notifications-applet-symbolic"
                           label: i18n("Do not disturb"); active: dnd.on; onClicked: dnd.toggle() }
                QsToggle { icon: caffeine.on ? "caffeine-cup-full-symbolic" : "caffeine-cup-empty-symbolic"
                           label: i18n("Caffeine"); active: caffeine.on; onClicked: caffeine.toggle() }
                QsToggle { icon: "night-light-symbolic"; label: i18n("Night Light")
                           active: nightLight.on; onClicked: nightLight.toggle() }
                QsToggle { icon: "power-profile-" + power.profile + "-symbolic"; label: power.label
                           active: power.profile !== "balanced"; onClicked: power.cycle() }
                QsToggle { icon: "accessories-screenshot-symbolic"; label: i18n("Screenshot")
                           onClicked: fullRep.launch("spectacle -r") }
                QsToggle { icon: "input-keyboard-symbolic"; onClicked: fullRep.launch("kcmshell6 kcm_keyboard")
                           label: { const l = kbd.layoutsList; const c = l && l[kbd.layout]
                                    return c ? (c.shortName || c.longName || "").toUpperCase() : i18n("Keyboard") } }
                QsToggle { icon: root.sinkOk && root.sink.muted ? "audio-volume-muted-symbolic" : "audio-volume-high-symbolic"
                           label: i18n("Mute"); active: root.sinkOk && root.sink.muted
                           onClicked: if (root.sinkOk) root.sink.muted = !root.sink.muted }
            }

            // brightness
            RowLayout {
                Layout.fillWidth: true
                spacing: 6
                visible: sb.isBrightnessAvailable && bright.info !== null
                PillSlider {
                    
                    Layout.fillWidth: true
                    icon: "display-brightness-symbolic"
                    from: bright.info && bright.info.max > 100 ? 1 : 0
                    to: bright.info ? bright.info.max : 100
                    value: bright.info ? bright.info.value : 0
                    onMoved: (v) => sb.setBrightness(bright.info.name, Math.round(v))
                }
            }
            // volume
            RowLayout {
                Layout.fillWidth: true
                spacing: 6
                visible: root.sinkOk
                PillSlider {
                    
                    Layout.fillWidth: true
                    icon: root.sinkOk && (root.sink.muted || root.sink.volume === 0) ? "audio-volume-muted-symbolic" : "audio-volume-high-symbolic"
                    from: 0; to: Vol.PulseAudio.NormalVolume
                    value: root.sinkOk ? root.sink.volume : 0
                    onMoved: (v) => { root.sink.volume = Math.round(v); if (v > 0) root.sink.muted = false }
                }
            }

            // footer: battery ............ edit widgets
            RowLayout {
                Layout.fillWidth: true
                Layout.leftMargin: 6
                Text {
                    visible: bat.hasBatteries
                    text: bat.percent + "%" + (bat.pluggedIn ? " \u00b7 " + i18n("Charging") : "")
                    color: m3.fgSurfaceVariant
                    font.family: m3.font; font.pixelSize: 12; font.weight: Font.Medium
                }
                Item { Layout.fillWidth: true }
                RoundBtn { icon: "document-edit-symbolic"; tip: i18n("Edit widgets")
                           onClicked: fullRep.launch("qdbus6 org.kde.plasmashell /PlasmaShell org.kde.PlasmaShell.toggleWidgetExplorer") }
            }
        }
    }
}
