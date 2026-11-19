import QtQuick
import QtQuick.Layouts
import QtQuick.Effects
import org.kde.plasma.plasmoid
import org.kde.plasma.core as PlasmaCore
import org.kde.plasma.private.mpris as Mpris
import org.kde.kirigami as Kirigami

// Clouva media card: cover art background (dimmed), title/artist, heart, prev/play/next.
PlasmoidItem {
    id: root
    M3 { id: m3 }
    Runner { id: sh }
    preferredRepresentation: fullRepresentation
    Plasmoid.backgroundHints: PlasmaCore.Types.NoBackground

    Mpris.Mpris2Model { id: mpris }
    readonly property var player: mpris.currentPlayer
    readonly property bool has: player !== null && player !== undefined
    readonly property bool playing: has && player.playbackStatus === Mpris.PlaybackStatus.Playing
    readonly property string art: has ? (player.artUrl || "") : ""
    property var liked: ({})
    readonly property string key: has ? (player.artist + "|" + player.track) : ""

    fullRepresentation: Item {
        Layout.minimumWidth: 300
        Layout.preferredWidth: 380
        Layout.minimumHeight: 130
        Layout.preferredHeight: 146

        // M3 icon button: 40dp target, state layer hover 8% / press 12%. filled=true -> M3 filled button (primary play).
        component Ctl: Item {
            id: ctl
            property string icon
            property real size: 24
            property bool filled: false
            property bool enabledCtl: true
            signal clicked()
            implicitWidth: filled ? 48 : 40; implicitHeight: filled ? 48 : 40
            opacity: enabledCtl ? 1 : 0.38
            Rectangle {
                anchors.fill: parent; radius: height / 2
                color: ctl.filled ? "white" : "white"
                opacity: ctl.filled ? (cma.pressed ? 0.80 : cma.containsMouse ? 0.88 : 0.94)
                                    : (cma.pressed ? 0.20 : cma.containsMouse ? 0.12 : 0)
                Behavior on opacity { NumberAnimation { duration: 150 } }
            }
            MaskIcon { anchors.centerIn: parent; width: ctl.size; height: ctl.size
                            source: ctl.icon; isMask: true; color: ctl.filled ? "#1b1b1f" : "white"
                            scale: cma.pressed ? 0.92 : 1
                            Behavior on scale { NumberAnimation { duration: 160; easing.type: Easing.OutCubic } } }
            MouseArea { id: cma; anchors.fill: parent; hoverEnabled: true; enabled: ctl.enabledCtl
                        cursorShape: Qt.PointingHandCursor; onClicked: ctl.clicked() }
        }

        Item {
            id: cardBox
            anchors.fill: parent
            anchors.margins: 6

            // shadow
            Rectangle { id: sb; anchors.fill: parent; radius: m3.radiusCard; color: "black"; visible: false }
            MultiEffect { source: sb; anchors.fill: sb; shadowEnabled: true; shadowBlur: 0.7
                          shadowColor: Qt.rgba(0, 0, 0, 0.35); shadowVerticalOffset: 2; blurMax: 16 }

            Item {
                id: content
                anchors.fill: parent
                layer.enabled: true
                layer.effect: MultiEffect {
                    maskEnabled: true
                    maskSource: roundMask
                    maskThresholdMin: 0.5; maskSpreadAtMin: 1.0
                }
                Rectangle { anchors.fill: parent; color: m3.dark ? m3.containerHigh : m3.mix(m3.primary, "#000000", 0.35) }
                Image {
                    id: cover
                    anchors.fill: parent
                    source: root.art
                    fillMode: Image.PreserveAspectCrop
                    asynchronous: true
                    sourceSize.width: 512
                    opacity: status === Image.Ready ? 1 : 0
                    Behavior on opacity { NumberAnimation { duration: 450; easing.type: Easing.OutCubic } }
                }
                Rectangle { // scrim for legibility
                    anchors.fill: parent
                    gradient: Gradient {
                        GradientStop { position: 0; color: Qt.rgba(0, 0, 0, 0.55) }
                        GradientStop { position: 1; color: Qt.rgba(0, 0, 0, 0.35) }
                    }
                }
            }
            Rectangle { id: roundMask; anchors.fill: parent; radius: m3.radiusCard; visible: false; layer.enabled: true }

            ColumnLayout {
                anchors.fill: parent
                anchors.leftMargin: 18; anchors.rightMargin: 10; anchors.topMargin: 14; anchors.bottomMargin: 10
                spacing: 0
                RowLayout {
                    Layout.fillWidth: true
                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 1
                        Text {
                            Layout.fillWidth: true
                            text: root.has ? (root.player.track || root.player.identity) : i18n("Nothing playing")
                            color: "white"; elide: Text.ElideRight
                            font.family: m3.font; font.pixelSize: 14; font.weight: Font.Medium
                        }
                        Text {
                            Layout.fillWidth: true
                            text: root.has ? (root.player.artist || root.player.identity) : i18n("Play something to see it here")
                            color: Qt.rgba(1, 1, 1, 0.78); elide: Text.ElideRight
                            font.family: m3.font; font.pixelSize: 12
                        }
                    }
                    Ctl {
                        visible: root.has
                        Layout.alignment: Qt.AlignTop
                        Layout.topMargin: -6
                        size: 20
                        icon: root.liked[root.key] ? "emblem-favorite-symbolic" : "love-symbolic"
                        onClicked: { const l = Object.assign({}, root.liked); l[root.key] = !l[root.key]; root.liked = l }
                    }
                }
                Item { Layout.fillHeight: true }
                RowLayout {
                    Layout.fillWidth: true
                    Item { Layout.fillWidth: true }
                    Ctl { icon: "media-skip-backward-symbolic"; enabledCtl: root.has && root.player.canGoPrevious
                          onClicked: root.player.Previous() }
                    Item { Layout.fillWidth: true }
                    Ctl { icon: root.playing ? "media-playback-pause-symbolic" : "media-playback-start-symbolic"; size: 26; filled: true
                          enabledCtl: root.has
                          onClicked: root.player.PlayPause() }
                    Item { Layout.fillWidth: true }
                    Ctl { icon: "media-skip-forward-symbolic"; enabledCtl: root.has && root.player.canGoNext
                          onClicked: root.player.Next() }
                    Item { Layout.fillWidth: true }
                }
            }
            MouseArea { // raise player on double-click of empty area
                anchors.fill: parent; z: -1
                onDoubleClicked: if (root.has && root.player.canRaise) root.player.Raise()
            }
        }
    }
}
