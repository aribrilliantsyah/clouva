import QtQuick
import QtQuick.Controls
import Qt5Compat.GraphicalEffects

Rectangle {
    id: root
    width: 1920
    height: 1080
    color: config.field || (dark ? "#000e25" : "#f5f6ff")

    readonly property bool dark: (config.variant || "light") === "dark"
    // Material You palette sampled from the Clouva-Aluminium wallpaper (seed #659cda)
    readonly property color cPrimary: config.primary || (dark ? "#68affc" : "#005c9d")
    readonly property color cOnPrimary: config.onPrimary || (dark ? "#003055" : "#edf3ff")
    readonly property color cPrimaryCont: config.primaryContainer || "#46a5ff"
    readonly property color cOnPrimaryCont: config.onPrimaryContainer || "#002442"
    readonly property color cText: config.text || (dark ? "#dbe5ff" : "#1a2e50")
    readonly property color cTextVar: config.textVariant || (dark ? "#98abd4" : "#485c80")
    readonly property color cField: config.field || (dark ? "#00193b" : "#f5f6ff")
    readonly property color cFieldHi: config.fieldHigh || (dark ? "#001f46" : "#e0e8ff")
    readonly property color cOutline: config.outline || (dark ? "#62769c" : "#64779d")
    readonly property color cError: config.error || (dark ? "#ff716c" : "#b01924")

    property bool active: false          // password UI shown
    property bool failed: false
    property int sessionIndex: (typeof sessionModel !== "undefined" && sessionModel.lastIndex >= 0) ? sessionModel.lastIndex : 0
    property int userIndex: (typeof userModel !== "undefined" && userModel.lastIndex >= 0) ? userModel.lastIndex : 0
    property string userName: ""
    property string userReal: ""
    property string userIcon: ""

    FontLoader { id: gsf; source: "RobotoFlex.ttf" }
    readonly property string fam: gsf.status === FontLoader.Ready ? gsf.name : "Sans"

    function loadUser() {
        if (typeof userModel === "undefined" || userModel.count === 0) return
        var i = Math.max(0, Math.min(userIndex, userModel.count - 1))
        var idx = userModel.index(i, 0)
        userName = userModel.data(idx, 257) || userModel.lastUser || ""      // NameRole
        userReal = userModel.data(idx, 258) || userName                       // RealNameRole
        userIcon = userModel.data(idx, 260) || ""
    }
    Component.onCompleted: { loadUser(); }

    // ---- background: sharp -> blurred on interaction ----
    Image {
        id: bgSharp
        anchors.fill: parent
        source: root.dark ? "bg-dark.jpg" : "bg-light.jpg"
        fillMode: Image.PreserveAspectCrop
        smooth: true
        asynchronous: false
    }
    Image {
        id: bgBlur
        anchors.fill: parent
        source: root.dark ? "bg-dark-blur.jpg" : "bg-light-blur.jpg"
        fillMode: Image.PreserveAspectCrop
        smooth: true
        opacity: root.active ? 1 : 0
        Behavior on opacity { NumberAnimation { duration: 380; easing.type: Easing.OutCubic } }
    }
    Rectangle {
        anchors.fill: parent
        color: config.scrim || (root.dark ? "#000a1a" : "#e9edfc")
        opacity: root.active ? (root.dark ? 0.38 : 0.30) : (root.dark ? 0.10 : 0.0)
        Behavior on opacity { NumberAnimation { duration: 380 } }
    }

    MouseArea {
        anchors.fill: parent
        onClicked: root.active = true
    }
    Keys.onPressed: function (e) { if (!root.active) { root.active = true } e.accepted = false }

    // ---- clock ----
    Column {
        id: clock
        anchors.horizontalCenter: parent.horizontalCenter
        y: root.active ? parent.height * 0.10 : parent.height * 0.16
        spacing: 6
        Behavior on y { NumberAnimation { duration: 380; easing.type: Easing.OutCubic } }
        Text {
            id: tm
            anchors.horizontalCenter: parent.horizontalCenter
            text: Qt.formatTime(clk.now, "h:mm AP")
            color: root.cText
            font.family: root.fam
            font.pixelSize: 112
            font.weight: Font.DemiBold
            font.letterSpacing: -3
        }
        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: Qt.formatDate(clk.now, "dddd, MMMM d, yyyy")
            color: root.cText
            font.family: root.fam
            font.pixelSize: 26
        }
    }
    QtObject { id: clk; property date now: new Date() }
    Timer { interval: 1000; running: true; repeat: true; onTriggered: clk.now = new Date() }

    // ---- login card ----
    Column {
        id: card
        anchors.horizontalCenter: parent.horizontalCenter
        y: parent.height * 0.34
        spacing: 14
        opacity: root.active ? 1 : 0
        visible: opacity > 0.01
        Behavior on opacity { NumberAnimation { duration: 320 } }

        Item {
            id: av
            width: 104; height: 104
            anchors.horizontalCenter: parent.horizontalCenter
            Rectangle {
                id: avBg
                anchors.fill: parent
                radius: width / 2
                color: root.cPrimaryCont
                Text {
                    anchors.centerIn: parent
                    text: (root.userReal || "?").charAt(0).toUpperCase()
                    color: root.cOnPrimaryCont
                    font.family: root.fam; font.pixelSize: 46; font.weight: Font.Medium
                    visible: avImg.status !== Image.Ready
                }
            }
            Image {
                id: avImg
                anchors.fill: parent
                source: root.userIcon
                fillMode: Image.PreserveAspectCrop
                sourceSize: Qt.size(208, 208)
                visible: false
            }
            Rectangle { id: avMask; anchors.fill: parent; radius: width / 2; visible: false }
            OpacityMask {
                anchors.fill: parent
                source: avImg
                maskSource: avMask
                visible: avImg.status === Image.Ready
            }
            Rectangle {
                anchors.fill: parent; radius: width / 2; color: "transparent"
                border.width: 3; border.color: root.cPrimary; opacity: 0.9
            }
        }

        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: root.userReal
            color: root.cText
            font.family: root.fam; font.pixelSize: 22; font.weight: Font.Medium
        }

        Rectangle {
            id: pwBox
            width: 320; height: 52
            radius: 26
            anchors.horizontalCenter: parent.horizontalCenter
            color: root.cField
            border.width: pw.activeFocus ? 2 : 1
            border.color: root.failed ? root.cError : (pw.activeFocus ? root.cPrimary : root.cOutline)
            Behavior on border.color { ColorAnimation { duration: 150 } }

            TextInput {
                id: pw
                anchors { left: parent.left; right: goBtn.left; leftMargin: 22; rightMargin: 8; verticalCenter: parent.verticalCenter }
                echoMode: TextInput.Password
                passwordCharacter: "\u2022"
                color: root.cText
                selectionColor: root.cPrimary
                selectedTextColor: root.cOnPrimary
                font.family: root.fam; font.pixelSize: 18
                clip: true
                focus: root.active
                enabled: !busy.running
                onTextChanged: if (root.failed) root.failed = false
                onAccepted: doLogin()
                Text {
                    anchors.fill: parent
                    verticalAlignment: Text.AlignVCenter
                    visible: pw.text.length === 0
                    text: root.failed ? "Wrong password" : "Password"
                    color: root.failed ? root.cError : root.cTextVar
                    font: pw.font
                }
            }
            Rectangle {
                id: goBtn
                width: 40; height: 40; radius: 20
                anchors { right: parent.right; rightMargin: 6; verticalCenter: parent.verticalCenter }
                color: pw.text.length > 0 ? root.cPrimary : root.cFieldHi
                Behavior on color { ColorAnimation { duration: 150 } }
                Text {
                    anchors.centerIn: parent
                    text: busy.running ? "\u2026" : "\u2192"
                    color: pw.text.length > 0 ? root.cOnPrimary : root.cTextVar
                    font.pixelSize: 22; font.family: root.fam
                }
                MouseArea { anchors.fill: parent; onClicked: doLogin() }
            }
            transform: Translate { id: shake; x: 0 }
        }
    }

    SequentialAnimation {
        id: shakeAnim
        NumberAnimation { target: shake; property: "x"; to: -14; duration: 55 }
        NumberAnimation { target: shake; property: "x"; to: 14; duration: 90 }
        NumberAnimation { target: shake; property: "x"; to: -8; duration: 80 }
        NumberAnimation { target: shake; property: "x"; to: 0; duration: 60 }
    }
    Timer { id: busy; interval: 4000 }

    function doLogin() {
        if (pw.text.length === 0 || busy.running) return
        busy.restart()
        sddm.login(root.userName, pw.text, root.sessionIndex)
    }
    Connections {
        target: sddm
        function onLoginFailed() {
            busy.stop(); root.failed = true; pw.text = ""; shakeAnim.restart(); pw.forceActiveFocus()
        }
    }

    // ---- bottom bar: session (left), power (center) ----
    Row {
        id: power
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: parent.bottom
        anchors.bottomMargin: parent.height * 0.12
        spacing: 38
        opacity: root.active ? 1 : 0
        visible: opacity > 0.01
        Behavior on opacity { NumberAnimation { duration: 320 } }

        Repeater {
            model: [
                { t: "Sleep", g: "\u23fe", ok: sddm.canSuspend, f: function () { sddm.suspend() } },
                { t: "Restart", g: "\u21bb", ok: sddm.canReboot, f: function () { sddm.reboot() } },
                { t: "Shut down", g: "\u23fb", ok: sddm.canPowerOff, f: function () { sddm.powerOff() } }
            ]
            delegate: Column {
                spacing: 8
                visible: modelData.ok
                Rectangle {
                    width: 56; height: 56; radius: 28
                    anchors.horizontalCenter: parent.horizontalCenter
                    color: ma.pressed ? root.cPrimary : (ma.containsMouse ? root.cPrimaryCont : root.cFieldHi)
                    Behavior on color { ColorAnimation { duration: 140 } }
                    Text {
                        anchors.centerIn: parent
                        text: modelData.g
                        color: ma.pressed ? root.cOnPrimary : (ma.containsMouse ? root.cOnPrimaryCont : root.cPrimary)
                        font.pixelSize: 26
                    }
                    MouseArea { id: ma; anchors.fill: parent; hoverEnabled: true; onClicked: modelData.f() }
                }
                Text {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: modelData.t
                    color: root.cTextVar
                    font.family: root.fam; font.pixelSize: 14
                }
            }
        }
    }

    // session picker
    Item {
        id: sess
        anchors { left: parent.left; bottom: parent.bottom; margins: 24 }
        width: sessBtn.width; height: 40
        opacity: root.active ? 1 : 0
        visible: opacity > 0.01 && typeof sessionModel !== "undefined" && sessionModel.rowCount() > 1
        Behavior on opacity { NumberAnimation { duration: 320 } }
        Rectangle {
            id: sessBtn
            height: 40; radius: 20
            width: st.implicitWidth + 36
            color: root.cFieldHi
            Text {
                id: st
                anchors.centerIn: parent
                text: sessMenu.items[root.sessionIndex] || "Session"
                color: root.cText
                font.family: root.fam; font.pixelSize: 15
            }
            MouseArea { anchors.fill: parent; onClicked: root.sessionIndex = (root.sessionIndex + 1) % Math.max(1, sessMenu.items.length) }
        }
        QtObject {
            id: sessMenu
            property var items: {
                var a = []
                if (typeof sessionModel === "undefined") return a
                for (var i = 0; i < sessionModel.rowCount(); i++)
                    a.push(sessionModel.data(sessionModel.index(i, 0), 260 /* NameRole */))
                return a
            }
        }
    }

    // keyboard layout / hint
    Text {
        anchors { right: parent.right; bottom: parent.bottom; margins: 24 }
        text: root.active ? "" : "Click or press any key"
        color: root.cTextVar
        font.family: root.fam; font.pixelSize: 15
        opacity: 0.85
    }
}
