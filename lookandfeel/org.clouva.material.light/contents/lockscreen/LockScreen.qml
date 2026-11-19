import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import QtQuick.Effects
import org.kde.kirigami as Kirigami
import org.kde.breeze.components
import org.kde.plasma.private.sessions

Item {
    id: root
    property bool debug: false
    property string notification
    signal clearPassword()
    signal notificationRepeated()
    property bool viewVisible: false
    property bool suspendToRamSupported: false
    property bool suspendToDiskSupported: false
    signal suspendToDisk()
    signal suspendToRam()

    implicitWidth: 800
    implicitHeight: 600

    readonly property color bg: Kirigami.Theme.backgroundColor
    readonly property bool dark: (bg.r * 0.299 + bg.g * 0.587 + bg.b * 0.114) < 0.5
    readonly property color accent: Kirigami.Theme.highlightColor
    readonly property color ink: dark ? "#f2f0f4" : "#1b1b1f"
    readonly property color inkDim: Qt.alpha(ink, 0.68)
    readonly property color glass: dark ? Qt.rgba(0.11, 0.11, 0.13, 0.55) : Qt.rgba(1, 1, 1, 0.55)
    readonly property color glassEdge: dark ? Qt.rgba(1, 1, 1, 0.10) : Qt.rgba(1, 1, 1, 0.65)

    property bool uiVisible: false
    property string failMsg: ""

    SessionManagement { id: sm }

    Connections {
        target: authenticator
        function onFailed(kind) {
            if (kind !== 0) return
            root.failMsg = "Wrong password"
            shake.restart()
            failTimer.restart()
            graceTimer.restart()
        }
        function onSucceeded() { Qt.quit() }
        function onInfoMessageChanged() { root.failMsg = authenticator.infoMessage }
        function onErrorMessageChanged() { root.failMsg = authenticator.errorMessage }
    }
    Timer { id: failTimer; interval: 3000; onTriggered: root.failMsg = "" }
    Timer { id: graceTimer; interval: 1500; onTriggered: { root.clearPassword(); authenticator.startAuthenticating() } }
    Timer { id: idleTimer; interval: 12000; onTriggered: if (!pass.text.length) root.uiVisible = false }

    // wallpaper + blur
    Item {
        id: stage
        anchors.fill: parent
        ShaderEffectSource {
            id: wpSrc
            anchors.fill: parent
            sourceItem: typeof wallpaper !== "undefined" ? wallpaper : null
            live: false
            visible: false
        }
        MultiEffect {
            anchors.fill: parent
            source: wpSrc
            autoPaddingEnabled: false
            blurEnabled: true
            blurMax: 64
            blur: 0.0
            saturation: 0
            brightness: 0
            Behavior on blur { NumberAnimation { duration: 450; easing.type: Easing.OutCubic } }
            Behavior on brightness { NumberAnimation { duration: 450 } }
            Behavior on saturation { NumberAnimation { duration: 450 } }
        }
        Rectangle {
            anchors.fill: parent
            color: "#ff0000"
            opacity: root.uiVisible ? 0.5 : (root.dark ? 0.10 : 0.0)
            Behavior on opacity { NumberAnimation { duration: 450 } }
        }
        Rectangle {
            anchors.fill: parent
            gradient: Gradient {
                GradientStop { position: 0.0; color: Qt.rgba(0, 0, 0, root.uiVisible ? 0 : 0.28) }
                GradientStop { position: 0.45; color: "transparent" }
            }
        }
    }

    MouseArea {
        id: area
        anchors.fill: parent
        hoverEnabled: true
        focus: true
        cursorShape: root.uiVisible ? Qt.ArrowCursor : Qt.BlankCursor
        property bool seen: false
        onPressed: { root.uiVisible = true; idleTimer.restart() }
        onPositionChanged: { if (seen) { root.uiVisible = true; idleTimer.restart() } seen = true }
        Keys.onPressed: event => { root.uiVisible = true; idleTimer.restart(); event.accepted = false }
        Keys.onEscapePressed: { root.uiVisible = false; root.clearPassword() }
    }
    Connections {
        target: root
        function onUiVisibleChanged() { if (root.uiVisible) { authenticator.startAuthenticating(); pass.forceActiveFocus() } }
    }

    // clock
    ColumnLayout {
        id: clockCol
        anchors.horizontalCenter: parent.horizontalCenter
        spacing: 2
        y: root.uiVisible ? parent.height * 0.14 : parent.height * 0.30
        Behavior on y { NumberAnimation { duration: 520; easing.type: Easing.OutCubic } }
        property date now: new Date()
        Timer { interval: 1000; running: true; repeat: true; onTriggered: clockCol.now = new Date() }

        Text {
            Layout.alignment: Qt.AlignHCenter
            text: Qt.formatDate(clockCol.now, "dddd, d MMMM")
            color: root.ink
            opacity: 0.92
            font.pixelSize: Math.round(root.height * 0.030)
            font.weight: Font.Medium
            font.letterSpacing: 0.4
            layer.enabled: true
            layer.effect: MultiEffect { shadowEnabled: true; shadowColor: "#66000000"; shadowBlur: 0.8; shadowVerticalOffset: 2 }
        }
        Text {
            Layout.alignment: Qt.AlignHCenter
            text: Qt.formatTime(clockCol.now, "HH:mm")
            color: root.ink
            font.pixelSize: Math.round(root.height * (root.uiVisible ? 0.17 : 0.22))
            font.weight: Font.Light
            font.letterSpacing: -2
            Behavior on font.pixelSize { NumberAnimation { duration: 520; easing.type: Easing.OutCubic } }
            layer.enabled: true
            layer.effect: MultiEffect { shadowEnabled: true; shadowColor: "#55000000"; shadowBlur: 1.0; shadowVerticalOffset: 3 }
        }
    }

    // login card
    Item {
        id: card
        width: 340
        height: cardCol.implicitHeight + 56
        anchors.horizontalCenter: parent.horizontalCenter
        y: parent.height * 0.52 + (root.uiVisible ? 0 : 36)
        opacity: root.uiVisible ? 1 : 0
        visible: opacity > 0
        Behavior on opacity { NumberAnimation { duration: 360; easing.type: Easing.OutCubic } }
        Behavior on y { NumberAnimation { duration: 480; easing.type: Easing.OutCubic } }

        transform: Translate { id: shakeT }
        SequentialAnimation {
            id: shake
            NumberAnimation { target: shakeT; property: "x"; to: -14; duration: 55 }
            NumberAnimation { target: shakeT; property: "x"; to: 14; duration: 90 }
            NumberAnimation { target: shakeT; property: "x"; to: -9; duration: 80 }
            NumberAnimation { target: shakeT; property: "x"; to: 9; duration: 70 }
            NumberAnimation { target: shakeT; property: "x"; to: 0; duration: 55 }
        }

        Rectangle {
            id: glassBg
            anchors.fill: parent
            radius: 32
            color: root.glass
            border.color: root.glassEdge
            border.width: 1
            layer.enabled: true
            layer.effect: MultiEffect { shadowEnabled: true; shadowColor: "#40000000"; shadowBlur: 1.0; shadowVerticalOffset: 10; shadowOpacity: 0.6 }
        }

        ColumnLayout {
            id: cardCol
            anchors.centerIn: parent
            width: parent.width - 56
            spacing: 14

            // avatar
            Item {
                Layout.alignment: Qt.AlignHCenter
                Layout.preferredWidth: 88; Layout.preferredHeight: 88
                Rectangle {
                    anchors.fill: parent; radius: width / 2
                    color: Qt.alpha(root.accent, 0.28)
                    Text {
                        anchors.centerIn: parent
                        visible: avatarImg.status !== Image.Ready
                        text: kscreenlocker_userName.length ? kscreenlocker_userName[0].toUpperCase() : "?"
                        color: root.accent
                        font.pixelSize: 40; font.weight: Font.Medium
                    }
                }
                Image {
                    id: avatarImg
                    anchors.fill: parent
                    source: kscreenlocker_userImage !== "" ? "file://" + kscreenlocker_userImage : ""
                    fillMode: Image.PreserveAspectCrop
                    sourceSize: Qt.size(176, 176)
                    visible: false
                }
                MultiEffect {
                    anchors.fill: parent
                    source: avatarImg
                    visible: avatarImg.status === Image.Ready
                    maskEnabled: true
                    maskSource: avMask
                }
                Rectangle { id: avMask; anchors.fill: parent; radius: width / 2; layer.enabled: true; visible: false }
            }
            Text {
                Layout.alignment: Qt.AlignHCenter
                text: kscreenlocker_userName
                color: root.ink
                font.pixelSize: 19; font.weight: Font.Medium
            }

            // password pill
            Rectangle {
                id: field
                Layout.fillWidth: true
                Layout.preferredHeight: 52
                radius: height / 2
                color: root.dark ? Qt.rgba(1, 1, 1, 0.09) : Qt.rgba(1, 1, 1, 0.70)
                border.width: pass.activeFocus ? 2 : 1
                border.color: root.failMsg !== "" ? "#e5484d" : (pass.activeFocus ? root.accent : Qt.alpha(root.ink, 0.12))
                Behavior on border.color { ColorAnimation { duration: 180 } }

                TextInput {
                    id: pass
                    anchors { left: parent.left; right: goBtn.left; verticalCenter: parent.verticalCenter; leftMargin: 22; rightMargin: 8 }
                    echoMode: TextInput.Password
                    passwordCharacter: "\u25CF"
                    passwordMaskDelay: 0
                    color: root.ink
                    selectionColor: root.accent
                    font.pixelSize: 16
                    clip: true
                    enabled: !authenticator.graceLocked
                    selectByMouse: true
                    onAccepted: if (root.uiVisible && text.length) { goBtn.go() }
                    Keys.onPressed: event => { idleTimer.restart() }
                    Text {
                        visible: !pass.text.length
                        anchors.verticalCenter: parent.verticalCenter
                        text: "Password"
                        color: root.inkDim
                        font.pixelSize: 16
                    }
                    Connections {
                        target: root
                        function onClearPassword() { pass.text = ""; pass.forceActiveFocus() }
                    }
                }
                Rectangle {
                    id: goBtn
                    width: 40; height: 40; radius: 20
                    anchors { right: parent.right; rightMargin: 6; verticalCenter: parent.verticalCenter }
                    color: pass.text.length ? root.accent : Qt.alpha(root.ink, 0.10)
                    Behavior on color { ColorAnimation { duration: 160 } }
                    scale: ma.pressed ? 0.92 : 1
                    Behavior on scale { NumberAnimation { duration: 90 } }
                    function go() { authenticator.respond(pass.text) }
                    Text {
                        anchors.centerIn: parent
                        text: "\u2192"
                        font.pixelSize: 20
                        color: pass.text.length ? Kirigami.Theme.highlightedTextColor : root.inkDim
                    }
                    MouseArea { id: ma; anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: goBtn.go() }
                }
            }

            Text {
                Layout.alignment: Qt.AlignHCenter
                Layout.preferredHeight: 18
                text: root.failMsg
                color: "#e5484d"
                font.pixelSize: 13
                opacity: root.failMsg !== "" ? 1 : 0
                Behavior on opacity { NumberAnimation { duration: 160 } }
            }
        }
    }

    // footer actions
    Row {
        id: foot
        anchors { bottom: parent.bottom; horizontalCenter: parent.horizontalCenter; bottomMargin: 34 }
        spacing: 14
        opacity: root.uiVisible ? 1 : 0
        visible: opacity > 0
        Behavior on opacity { NumberAnimation { duration: 360 } }
        Repeater {
            model: [
                { t: "Sleep", g: "\u263E", ok: sm.canSuspend, f: function() { sm.suspend() } },
                { t: "Switch user", g: "\u21C4", ok: sm.canSwitchUser, f: function() { sm.switchUser() } }
            ]
            delegate: Rectangle {
                required property var modelData
                visible: modelData.ok
                height: 42; width: lbl.implicitWidth + 40; radius: 21
                color: hov.containsMouse ? Qt.alpha(root.ink, 0.16) : root.glass
                border.color: root.glassEdge
                Behavior on color { ColorAnimation { duration: 120 } }
                Text { id: lbl; anchors.centerIn: parent; text: parent.modelData.g + "  " + parent.modelData.t; color: root.ink; font.pixelSize: 14 }
                MouseArea { id: hov; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: parent.modelData.f() }
            }
        }
    }
    Battery {
        anchors { bottom: parent.bottom; right: parent.right; margins: 20 }
        opacity: root.uiVisible ? 1 : 0
    }

    Component.onCompleted: authenticator.startAuthenticating()
}
