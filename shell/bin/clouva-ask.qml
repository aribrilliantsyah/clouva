import QtQuick
import QtQuick.Window
import QtQuick.Controls.Basic
import QtQuick.Layouts
import QtQuick.Effects

// Clouva "G" hub: one prompt pill, four modes (Search files / Ask AI / Web / Image).
// Backend lives in clouva-ask (bridge). Visual language = M3 tonal surfaces, Roboto Flex.
Window {
    id: win
    width: 700
    // fixed-size transparent surface: the card animates its own height inside it
    // (resizing a Wayland toplevel every frame is what made the old animation stutter)
    height: Math.min(720, Screen.height - y - 8)
    visible: true
    color: "transparent"
    flags: Qt.FramelessWindowHint | Qt.WindowStaysOnTopHint | Qt.Dialog
    title: "Clouva"
    x: (Screen.width - width) / 2
    y: Math.round(Screen.height * 0.14)

    // ---------- palette ----------
    readonly property var c: bridge.colors
    function mix(a, b, t) { return Qt.rgba(a.r + (b.r - a.r) * t, a.g + (b.g - a.g) * t, a.b + (b.b - a.b) * t, 1) }
    function fga(a) { return Qt.rgba(fg.r, fg.g, fg.b, a) }
    readonly property color bg: c.bg
    readonly property color fg: c.fg
    readonly property color primary: c.primary
    readonly property bool dark: (bg.r * 0.299 + bg.g * 0.587 + bg.b * 0.114) < 0.5
    readonly property color surface: mix(bg, primary, dark ? 0.14 : 0.08)
    readonly property color high: mix(bg, primary, dark ? 0.26 : 0.18)
    readonly property color pc: dark ? primary : mix(primary, bg, 0.6)
    readonly property color onPc: dark ? c.onPrimary : mix(primary, "#000000", 0.55)
    readonly property string ff: "Roboto Flex"

    // ---------- state ----------
    property string mode: "search"     // search | chat | web | image
    readonly property var modes: [
        { id: "search", label: "Search" },
        { id: "chat",   label: "Ask AI" },
        { id: "web",    label: "Web" },
        { id: "image",  label: "Image" }
    ]
    function setMode(m) { mode = m; showHistory = false; input.forceActiveFocus(); if (m === "search") bridge.search(input.text) }
    function cycleMode(d) {
        var i = 0
        for (var k = 0; k < modes.length; k++) if (modes[k].id === mode) i = k
        setMode(modes[(i + d + modes.length) % modes.length].id)
    }
    function submit() {
        var t = input.text.trim()
        if (!t) return
        if (mode === "search") {
            if (list.count > 0 && list.currentIndex >= 0 && list.currentIndex < bridge.results.length) {
                bridge.openPath(bridge.results[list.currentIndex].path); hideHub()
            }
        } else if (mode === "image") {
            bridge.makeImage(t)
        } else {
            bridge.ask(mode, t); input.text = ""
        }
    }
    property real hiddenAt: 0
    property bool showHistory: false
    function hideHub() {
        win.hiddenAt = Date.now()
        visible = false
        if (!bridge.busy && bridge.turns.length === 0 && bridge.image === "") Qt.quit()
        else quitTimer.restart()
    }
    function showHub() {
        if (!bridge.busy && Date.now() - win.hiddenAt > 120000) { bridge.reset(); input.text = ""; mode = "search" }
        visible = true; raise(); requestActivate(); input.forceActiveFocus()
    }
    Timer { id: quitTimer; interval: 600000; onTriggered: if (!win.visible && !bridge.busy) Qt.quit() }
    Connections {
        target: bridge
        function onToggleRequested() { win.visible ? win.hideHub() : win.showHub() }
        function onBusyChanged() { if (!bridge.busy) Qt.callLater(function () { input.forceActiveFocus() }) }
        function onFinished(kind, preview) {
            if (!win.visible) bridge.notify(kind === "image" ? "Image ready" : "Clouva", preview)
            Qt.callLater(function () { if (turnsList.count > 0) turnsList.positionViewAtIndex(turnsList.count - 1, ListView.Beginning) })
        }
    }
    property bool wasActive: false
    onActiveChanged: {
        if (active) { wasActive = true; return }
        if (wasActive && visible && !bridge.busy && mode === "search" && input.text === "") hideHub()
    }
    Shortcut { sequence: "Esc"; onActivated: win.showHistory ? win.showHistory = false : win.hideHub() }
    Shortcut { sequence: "Ctrl+N"; onActivated: { win.showHistory = false; bridge.newChat(); if (win.mode !== "web") win.mode = "chat"; input.forceActiveFocus() } }
    Shortcut { sequence: "Ctrl+H"; onActivated: if (win.mode === "chat" || win.mode === "web") win.showHistory = !win.showHistory }
    Shortcut { sequence: "Ctrl+1"; onActivated: win.setMode("search") }
    Shortcut { sequence: "Ctrl+2"; onActivated: win.setMode("chat") }
    Shortcut { sequence: "Ctrl+3"; onActivated: win.setMode("web") }
    Shortcut { sequence: "Ctrl+4"; onActivated: win.setMode("image") }

    MouseArea { anchors.fill: parent; z: -5; onClicked: if (!bridge.busy) win.hideHub() }

    // shadow
    Rectangle {
        anchors.fill: card; anchors.margins: -1; anchors.topMargin: 4
        radius: card.radius + 2
        color: "#000000"; opacity: 0.18
        z: -1
    }

    Rectangle {
        id: card
        anchors.top: parent.top; anchors.topMargin: 16
        anchors.horizontalCenter: parent.horizontalCenter
        width: parent.width - 32
        height: col.implicitHeight + 28
        radius: 28
        clip: true
        color: win.surface
        border.width: 1; border.color: win.fga(0.06)

        opacity: 0; scale: 0.96
        Component.onCompleted: {
            opacity = 1; scale = 1; input.forceActiveFocus()
            // test hooks: CLOUVA_HUB_MODE / CLOUVA_HUB_Q prefill the hub (screenshots, launchers)
            var m = bridge.env("CLOUVA_HUB_MODE"); if (m) win.mode = m
            var t = bridge.env("CLOUVA_HUB_Q"); if (t) input.text = t
            if (bridge.env("CLOUVA_HUB_HIST")) win.showHistory = true
        }
        Behavior on opacity { NumberAnimation { duration: 240; easing.type: Easing.OutCubic } }
        Behavior on scale { NumberAnimation { duration: 320; easing.type: Easing.OutBack; easing.overshoot: 1.4 } }

        ColumnLayout {
            id: col
            anchors.left: parent.left; anchors.right: parent.right; anchors.top: parent.top
            anchors.margins: 14
            spacing: 0

            // ---------------- prompt pill ----------------
            Rectangle {
                Layout.fillWidth: true
                Layout.bottomMargin: 10
                implicitHeight: 52
                radius: 26
                color: win.high
                RowLayout {
                    anchors.fill: parent; anchors.leftMargin: 8; anchors.rightMargin: 8
                    spacing: 8
                    Rectangle {
                        implicitWidth: 36; implicitHeight: 36; radius: 18
                        color: win.pc
                        // vector G (circle-centred, bbox 18x18 of 24): optically symmetric in the disc, unlike the font glyph
                        Item {
                            id: gMark
                            anchors.centerIn: parent
                            width: 22; height: 22
                            Image {
                                id: gImg
                                anchors.fill: parent
                                source: Qt.resolvedUrl("../qs/glyphs/hub.svg")
                                sourceSize: Qt.size(88, 88)
                                smooth: true; mipmap: true
                                layer.enabled: true
                                layer.effect: MultiEffect { brightness: 1.0; colorization: 1.0; colorizationColor: win.onPc }
                            }
                            NumberAnimation { id: spin; target: gMark; property: "rotation"; from: 0; to: 360; duration: 1100; loops: Animation.Infinite; running: false }
                            NumberAnimation { id: settle; target: gMark; property: "rotation"; to: 360; duration: 380; easing.type: Easing.OutCubic
                                              onFinished: gMark.rotation = 0 }
                            Connections {
                                target: bridge
                                function onBusyChanged() {
                                    if (bridge.busy) { settle.stop(); gMark.rotation = 0; spin.start() }
                                    else if (spin.running) { spin.stop(); settle.start() }
                                }
                            }
                        }
                    }
                    TextField {
                        id: input
                        Layout.fillWidth: true
                        placeholderText: win.mode === "search" ? "Search files and folders…"
                                       : win.mode === "chat" ? (bridge.turns.length > 0 ? "Reply…" : bridge.context.length ? "Ask about the selected text…" : "Ask anything…")
                                       : win.mode === "web" ? (bridge.turns.length > 0 ? "Follow up…" : "Search the web…")
                                       : "Describe an image to generate…"
                        placeholderTextColor: win.fga(0.55)
                        color: win.fg
                        font.family: win.ff; font.pixelSize: 15
                        background: Item {}
                        selectByMouse: true
                        enabled: !bridge.busy
                        onTextChanged: if (win.mode === "search") bridge.search(text)
                        onAccepted: win.submit()
                        Keys.onTabPressed: win.cycleMode(1)
                        Keys.onBacktabPressed: win.cycleMode(-1)
                        Keys.onDownPressed: if (win.mode === "search") list.incrementCurrentIndex()
                        Keys.onUpPressed: if (win.mode === "search") list.decrementCurrentIndex()
                    }
                    Rectangle {
                        id: send
                        implicitWidth: 36; implicitHeight: 36; radius: 18
                        color: input.text.length || bridge.busy ? win.pc : "transparent"
                        Behavior on color { ColorAnimation { duration: 200 } }
                        scale: sendMa.pressed ? 0.9 : 1
                        Behavior on scale { NumberAnimation { duration: 200; easing.type: Easing.OutBack } }
                        Text { anchors.centerIn: parent; text: bridge.busy ? "■" : (win.mode === "search" ? "↵" : "↑")
                               color: input.text.length || bridge.busy ? win.onPc : win.fg
                               font.pixelSize: bridge.busy ? 12 : 18; font.weight: Font.Bold }
                        MouseArea { id: sendMa; anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                                    onClicked: bridge.busy ? bridge.cancel() : win.submit() }
                    }
                }
            }

            // ---------------- mode chips ----------------
            RowLayout {
                Layout.fillWidth: true
                Layout.leftMargin: 4
                spacing: 8
                Repeater {
                    model: win.modes
                    delegate: Rectangle {
                        required property var modelData
                        readonly property bool on: win.mode === modelData.id
                        implicitWidth: chipLbl.implicitWidth + 28; implicitHeight: 32; radius: 16
                        color: on ? win.pc : (chipMa.containsMouse ? win.high : "transparent")
                        border.width: on ? 0 : 1; border.color: win.fga(0.16)
                        Behavior on color { ColorAnimation { duration: 150 } }
                        scale: chipMa.pressed ? 0.94 : 1
                        Behavior on scale { NumberAnimation { duration: 180; easing.type: Easing.OutCubic } }
                        Text { id: chipLbl; anchors.centerIn: parent; text: modelData.label
                               color: on ? win.onPc : win.fg
                               font.family: win.ff; font.pixelSize: 13; font.weight: Font.Medium }
                        MouseArea { id: chipMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                                    onClicked: win.setMode(modelData.id) }
                    }
                }
                Item { Layout.fillWidth: true }
                // context chip (selection/clipboard) for AI modes
                Rectangle {
                    visible: bridge.context.length > 0 && (win.mode === "chat" || win.mode === "web")
                    implicitWidth: Math.min(260, ctxLbl.implicitWidth + 40); implicitHeight: 28; radius: 14
                    color: "transparent"; border.width: 1; border.color: win.fga(0.16)
                    Text { id: ctxLbl; anchors.left: parent.left; anchors.leftMargin: 10; anchors.right: ctxX.left; anchors.rightMargin: 4
                           anchors.verticalCenter: parent.verticalCenter
                           text: "Context: " + bridge.context.replace(/\s+/g, " ").slice(0, 60)
                           elide: Text.ElideRight; color: win.fga(0.75); font.family: win.ff; font.pixelSize: 12 }
                    Text { id: ctxX; anchors.right: parent.right; anchors.rightMargin: 10; anchors.verticalCenter: parent.verticalCenter
                           text: "✕"; color: win.fg; font.pixelSize: 12
                           MouseArea { anchors.fill: parent; anchors.margins: -6; cursorShape: Qt.PointingHandCursor; onClicked: bridge.clearContext() } }
                }
                Rectangle {
                    visible: (win.mode === "chat" || win.mode === "web") && bridge.sessions.length > 0
                    implicitWidth: hl.implicitWidth + 24; implicitHeight: 28; radius: 14
                    color: win.showHistory ? win.pc : (hMa.containsMouse ? win.high : "transparent")
                    Text { id: hl; anchors.centerIn: parent; text: "History"; color: win.showHistory ? win.onPc : win.fg; font.family: win.ff; font.pixelSize: 12 }
                    MouseArea { id: hMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                                onClicked: win.showHistory = !win.showHistory }
                }
                Rectangle {
                    visible: (win.mode === "chat" || win.mode === "web") && bridge.turns.length > 0 && !bridge.busy
                    implicitWidth: nl.implicitWidth + 24; implicitHeight: 28; radius: 14
                    color: nlMa.containsMouse ? win.high : "transparent"
                    Text { id: nl; anchors.centerIn: parent; text: "New chat"; color: win.fg; font.family: win.ff; font.pixelSize: 12 }
                    MouseArea { id: nlMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                                onClicked: { win.showHistory = false; bridge.newChat(); input.forceActiveFocus() } }
                }
            }

            // ---------------- saved chats ----------------
            ListView {
                id: histList
                readonly property bool want: win.showHistory && (win.mode === "chat" || win.mode === "web")
                visible: Layout.preferredHeight > 0.5
                opacity: want ? 1 : 0
                Behavior on opacity { NumberAnimation { duration: 200; easing.type: Easing.OutCubic } }
                Layout.fillWidth: true
                Layout.preferredHeight: want ? Math.min(360, contentHeight) : 0
                Layout.topMargin: want ? 10 : 0
                Behavior on Layout.topMargin { NumberAnimation { duration: 300; easing.type: Easing.OutCubic } }
                Behavior on Layout.preferredHeight { NumberAnimation { duration: 300; easing.type: Easing.OutCubic } }
                clip: true; spacing: 2
                model: bridge.sessions
                boundsBehavior: Flickable.StopAtBounds
                ScrollBar.vertical: ScrollBar { policy: ScrollBar.AsNeeded }
                delegate: Rectangle {
                    id: hrow
                    required property var modelData
                    width: histList.width; height: 56; radius: 16
                    readonly property bool cur: modelData.id === bridge.sessionId
                    color: cur ? Qt.rgba(win.primary.r, win.primary.g, win.primary.b, win.dark ? 0.30 : 0.22)
                               : (hrma.containsMouse ? Qt.rgba(win.primary.r, win.primary.g, win.primary.b, win.dark ? 0.18 : 0.12) : "transparent")
                    Behavior on color { ColorAnimation { duration: 120 } }
                    MouseArea { id: hrma; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                                onClicked: { bridge.openSession(modelData.id); win.showHistory = false; input.forceActiveFocus() } }
                    RowLayout {
                        anchors.fill: parent; anchors.leftMargin: 16; anchors.rightMargin: 10; spacing: 10
                        ColumnLayout {
                            Layout.fillWidth: true; spacing: 0
                            Text { Layout.fillWidth: true; text: modelData.title; elide: Text.ElideRight; color: win.fg
                                   font.family: win.ff; font.pixelSize: 14; font.weight: Font.Medium }
                            Text { Layout.fillWidth: true; text: modelData.preview; elide: Text.ElideRight; color: win.fga(0.65)
                                   font.family: win.ff; font.pixelSize: 12 }
                        }
                        Text { text: Qt.formatDateTime(new Date(modelData.updated * 1000), "d MMM HH:mm"); color: win.fga(0.55)
                               font.family: win.ff; font.pixelSize: 11 }
                        Rectangle {
                            implicitWidth: 28; implicitHeight: 28; radius: 14
                            color: dma.containsMouse ? win.fga(0.12) : "transparent"
                            Text { anchors.centerIn: parent; text: "✕"; color: win.fga(0.7); font.pixelSize: 12 }
                            MouseArea { id: dma; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                                        onClicked: bridge.deleteSession(modelData.id) }
                        }
                    }
                }
            }

            // ---------------- search results ----------------
            ListView {
                id: list
                readonly property bool want: win.mode === "search" && (bridge.results.length > 0 || input.text.trim().length >= 2)
                visible: Layout.preferredHeight > 0.5
                opacity: want ? 1 : 0
                Behavior on opacity { NumberAnimation { duration: 200; easing.type: Easing.OutCubic } }
                Layout.fillWidth: true
                Layout.preferredHeight: want ? Math.min(400, contentHeight) : 0
                Layout.topMargin: want ? 10 : 0
                Behavior on Layout.topMargin { NumberAnimation { duration: 300; easing.type: Easing.OutCubic } }
                Behavior on Layout.preferredHeight { NumberAnimation { duration: 300; easing.type: Easing.OutCubic } }
                clip: true
                spacing: 2
                model: bridge.results
                currentIndex: 0
                boundsBehavior: Flickable.StopAtBounds
                ScrollBar.vertical: ScrollBar { policy: ScrollBar.AsNeeded }
                delegate: Rectangle {
                    id: row
                    required property var modelData
                    required property int index
                    width: list.width; height: 56; radius: 16
                    readonly property bool sel: ListView.isCurrentItem || rma.containsMouse
                    color: sel ? Qt.rgba(win.primary.r, win.primary.g, win.primary.b, win.dark ? 0.22 : 0.16) : "transparent"
                    Behavior on color { ColorAnimation { duration: 120 } }
                    RowLayout {
                        anchors.fill: parent; anchors.leftMargin: 12; anchors.rightMargin: 8; spacing: 14
                        Item {
                            implicitWidth: 36; implicitHeight: 36
                            Image { anchors.fill: parent; visible: !modelData.thumb
                                    source: "image://icons/" + modelData.icon; sourceSize: Qt.size(36, 36) }
                            Image { anchors.fill: parent; visible: modelData.thumb; asynchronous: true
                                    source: modelData.thumb ? "file://" + modelData.path : ""
                                    sourceSize: Qt.size(72, 72); fillMode: Image.PreserveAspectCrop }
                        }
                        ColumnLayout {
                            Layout.fillWidth: true; spacing: 0
                            Text { Layout.fillWidth: true; text: modelData.name; elide: Text.ElideMiddle; color: win.fg
                                   font.family: win.ff; font.pixelSize: 14; font.weight: Font.Medium }
                            Text { Layout.fillWidth: true; text: modelData.dir; elide: Text.ElideLeft; color: win.fga(0.65)
                                   font.family: win.ff; font.pixelSize: 12 }
                        }
                        Rectangle {
                            visible: row.sel
                            implicitWidth: 32; implicitHeight: 32; radius: 16
                            color: fma.containsMouse ? win.fga(0.10) : "transparent"
                            Text { anchors.centerIn: parent; text: "⌂"; color: win.fga(0.8); font.pixelSize: 16 }
                            MouseArea { id: fma; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                                        onClicked: { bridge.openFolder(modelData.path); win.hideHub() } }
                        }
                    }
                    MouseArea { id: rma; anchors.fill: parent; hoverEnabled: true; z: -1; cursorShape: Qt.PointingHandCursor
                                onClicked: { bridge.openPath(modelData.path); win.hideHub() }
                                onEntered: list.currentIndex = index }
                }
                footer: Column {
                    width: list.width
                    topPadding: 4
                    Repeater {
                        model: input.text.trim().length >= 2 ? [
                            { t: "Ask AI: “" + input.text.trim() + "”", m: "chat" },
                            { t: "Search the web for “" + input.text.trim() + "”", m: "web" }
                        ] : []
                        delegate: Rectangle {
                            required property var modelData
                            width: list.width; height: 44; radius: 16
                            color: fa.containsMouse ? Qt.rgba(win.primary.r, win.primary.g, win.primary.b, win.dark ? 0.22 : 0.16) : "transparent"
                            Text { anchors.left: parent.left; anchors.leftMargin: 62; anchors.right: parent.right; anchors.rightMargin: 12
                                   anchors.verticalCenter: parent.verticalCenter; text: modelData.t; elide: Text.ElideRight
                                   color: win.fg; font.family: win.ff; font.pixelSize: 14 }
                            Rectangle { x: 12; anchors.verticalCenter: parent.verticalCenter; width: 32; height: 32; radius: 16; color: win.pc
                                        Text { anchors.centerIn: parent; text: modelData.m === "chat" ? "✦" : "⌕"; color: win.onPc; font.pixelSize: 16 } }
                            MouseArea { id: fa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                                        onClicked: { var q = input.text.trim(); win.mode = modelData.m; input.text = ""; bridge.ask(modelData.m, q) } }
                        }
                    }
                }
                Text {
                    anchors.centerIn: parent
                    visible: bridge.results.length === 0 && list.count === 0 && false
                    text: ""
                }
            }

            // ---------------- chat / web conversation ----------------
            ListView {
                id: turnsList
                readonly property bool want: !win.showHistory && (win.mode === "chat" || win.mode === "web") && (bridge.turns.length > 0 || bridge.busy || bridge.error.length > 0)
                visible: Layout.preferredHeight > 0.5
                opacity: want ? 1 : 0
                Behavior on opacity { NumberAnimation { duration: 200; easing.type: Easing.OutCubic } }
                Layout.fillWidth: true
                Layout.preferredHeight: want ? Math.min(440, contentHeight) : 0
                Layout.topMargin: want ? 10 : 0
                Behavior on Layout.topMargin { NumberAnimation { duration: 300; easing.type: Easing.OutCubic } }
                Behavior on Layout.preferredHeight { NumberAnimation { duration: 300; easing.type: Easing.OutCubic } }
                clip: true
                spacing: 8
                model: bridge.turns
                boundsBehavior: Flickable.StopAtBounds
                ScrollBar.vertical: ScrollBar { policy: ScrollBar.AsNeeded }
                delegate: Item {
                    id: turn
                    required property var modelData
                    readonly property bool user: modelData.role === "user"
                    width: turnsList.width
                    height: user ? ub.height : ab.height
                    Rectangle {
                        id: ub
                        visible: turn.user
                        anchors.right: parent.right
                        width: Math.min(parent.width * 0.8, ut.implicitWidth + 28)
                        height: ut.implicitHeight + 20
                        radius: 20
                        color: win.pc
                        Text { id: ut; anchors.fill: parent; anchors.margins: 14; anchors.topMargin: 10; anchors.bottomMargin: 10
                               text: modelData.text; wrapMode: Text.Wrap; color: win.onPc
                               font.family: win.ff; font.pixelSize: 14 }
                    }
                    Rectangle {
                        id: ab
                        visible: !turn.user
                        width: parent.width
                        height: at.implicitHeight + 62
                        radius: 20
                        color: Qt.rgba(win.bg.r, win.bg.g, win.bg.b, 0.7)
                        TextEdit {
                            id: at
                            x: 16; y: 14; width: parent.width - 32
                            readOnly: true; selectByMouse: true; wrapMode: Text.Wrap
                            textFormat: Text.MarkdownText
                            text: turn.user ? "" : modelData.text
                            color: win.fg; font.family: win.ff; font.pixelSize: 14
                            onLinkActivated: (l) => Qt.openUrlExternally(l)
                        }
                        Rectangle {
                            anchors.left: parent.left; anchors.leftMargin: 12; anchors.bottom: parent.bottom; anchors.bottomMargin: 10
                            implicitWidth: cpl.implicitWidth + 24; implicitHeight: 30; radius: 15
                            color: cpm.containsMouse ? win.high : "transparent"
                            border.width: 1; border.color: win.fga(0.16)
                            Text { id: cpl; anchors.centerIn: parent; text: "Copy"; color: win.fg; font.family: win.ff; font.pixelSize: 12; font.weight: Font.Medium }
                            MouseArea { id: cpm; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                                        onClicked: bridge.copy(modelData.text) }
                        }
                    }
                }
                footer: Item {
                    width: turnsList.width
                    height: (bridge.busy || bridge.error.length > 0) ? 52 : 0
                    visible: height > 0.5
                    clip: true
                    opacity: height > 0 ? Math.min(1, height / 52) : 0
                    Behavior on height { NumberAnimation { duration: 260; easing.type: Easing.OutCubic } }
                    Text {
                        anchors.left: parent.left; anchors.leftMargin: 14; anchors.verticalCenter: parent.verticalCenter
                        width: parent.width - 28
                        text: bridge.busy ? (win.mode === "web" ? "Searching the web…" : "Thinking…") : "⚠ " + bridge.error
                        wrapMode: Text.Wrap
                        color: bridge.busy ? win.fga(0.7) : "#d93025"
                        font.family: win.ff; font.pixelSize: 13
                        SequentialAnimation on opacity {
                            running: bridge.busy; loops: Animation.Infinite
                            NumberAnimation { to: 0.35; duration: 700; easing.type: Easing.InOutSine }
                            NumberAnimation { to: 1; duration: 700; easing.type: Easing.InOutSine }
                        }
                    }
                }
                onCountChanged: Qt.callLater(function () { if (count > 0) positionViewAtIndex(count - 1, ListView.Beginning) })
            }

            // ---------------- image generation ----------------
            Rectangle {
                id: imgBox
                readonly property bool want: win.mode === "image" && (bridge.busy || bridge.image.length > 0 || bridge.error.length > 0)
                visible: Layout.preferredHeight > 0.5
                opacity: want ? 1 : 0
                Behavior on opacity { NumberAnimation { duration: 200; easing.type: Easing.OutCubic } }
                Layout.fillWidth: true
                Layout.preferredHeight: want ? (bridge.image.length > 0 ? 420 : 110) : 0
                Layout.topMargin: want ? 10 : 0
                Behavior on Layout.topMargin { NumberAnimation { duration: 300; easing.type: Easing.OutCubic } }
                radius: 20
                color: Qt.rgba(win.bg.r, win.bg.g, win.bg.b, 0.7)
                clip: true
                Behavior on Layout.preferredHeight { NumberAnimation { duration: 300; easing.type: Easing.OutCubic } }
                ColumnLayout {
                    anchors.centerIn: parent
                    visible: bridge.image.length === 0
                    spacing: 6
                    width: parent.width - 48
                    Text { Layout.alignment: Qt.AlignHCenter; Layout.fillWidth: true; horizontalAlignment: Text.AlignHCenter; wrapMode: Text.Wrap
                           text: bridge.busy ? "Generating image…" : "⚠ " + bridge.error
                           color: bridge.busy ? win.fga(0.85) : "#d93025"
                           font.family: win.ff; font.pixelSize: 14; font.weight: Font.Medium }
                    Text { visible: bridge.busy; Layout.fillWidth: true; horizontalAlignment: Text.AlignHCenter; wrapMode: Text.Wrap
                           text: "This can take a couple of minutes. Press Esc to hide, you'll get a notification when it's ready."
                           color: win.fga(0.6); font.family: win.ff; font.pixelSize: 12 }
                }
                Image {
                    id: preview
                    visible: bridge.image.length > 0
                    anchors.left: parent.left; anchors.right: parent.right; anchors.top: parent.top; anchors.bottom: actions.top
                    anchors.margins: 12
                    source: bridge.image.length ? "file://" + bridge.image : ""
                    fillMode: Image.PreserveAspectFit
                    asynchronous: true; cache: false
                    sourceSize: Qt.size(1024, 1024)
                }
                RowLayout {
                    id: actions
                    visible: bridge.image.length > 0
                    anchors.left: parent.left; anchors.right: parent.right; anchors.bottom: parent.bottom
                    anchors.margins: 12; height: 34
                    spacing: 8
                    Item { Layout.fillWidth: true }
                    Repeater {
                        model: [{ t: "Copy image", a: "copy" }, { t: "Open", a: "open" }, { t: "Show in folder", a: "folder" }]
                        delegate: Rectangle {
                            required property var modelData
                            implicitWidth: al.implicitWidth + 28; implicitHeight: 34; radius: 17
                            color: modelData.a === "copy" ? win.pc : (am.containsMouse ? win.high : "transparent")
                            border.width: modelData.a === "copy" ? 0 : 1; border.color: win.fga(0.16)
                            scale: am.pressed ? 0.94 : 1
                            Behavior on scale { NumberAnimation { duration: 200; easing.type: Easing.OutBack } }
                            Text { id: al; anchors.centerIn: parent; text: modelData.t
                                   color: modelData.a === "copy" ? win.onPc : win.fg
                                   font.family: win.ff; font.pixelSize: 13; font.weight: Font.Medium }
                            MouseArea { id: am; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                                        onClicked: modelData.a === "copy" ? bridge.copyImage(bridge.image)
                                                 : modelData.a === "open" ? bridge.openPath(bridge.image)
                                                 : bridge.openFolder(bridge.image) }
                        }
                    }
                }
            }
        }
    }
}
