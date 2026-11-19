import QtQuick
import QtQuick.Layouts
import org.kde.plasma.plasmoid
import org.kde.plasma.core as PlasmaCore
import org.kde.plasma.plasma5support as P5S
import org.kde.kirigami as Kirigami

// Clouva shelf "G" button. Left click: Clouva hub (search files, ask AI, web, generate images; same as Meta+G).
// Middle click: KRunner. Context menu: pick a hub mode.
PlasmoidItem {
    id: root
    M3 { id: m3 }
    preferredRepresentation: fullRepresentation
    Plasmoid.backgroundHints: PlasmaCore.Types.NoBackground
    toolTipMainText: i18n("Clouva")
    toolTipSubText: i18n("Search files, ask AI, web, create images · Meta+G")

    P5S.DataSource {
        id: exec
        engine: "executable"
        onNewData: (src) => disconnectSource(src)
        function run(cmd) { connectSource(cmd) }
    }
    function hub() { exec.run("clouva-ask") }
    function krunner() { exec.run("qdbus6 org.kde.krunner /App org.kde.krunner.App.toggleDisplay") }

    Plasmoid.contextualActions: [
        PlasmaCore.Action {
            text: i18n("Search files and apps (KRunner)")
            icon.name: "system-search"
            onTriggered: root.krunner()
        },
        PlasmaCore.Action {
            text: i18n("All applications")
            icon.name: "view-app-grid-symbolic"
            onTriggered: exec.run("qdbus6 org.kde.plasmashell /PlasmaShell org.kde.PlasmaShell.activateLauncherMenu")
        }
    ]

    fullRepresentation: MouseArea {
        id: ma
        readonly property real thick: Plasmoid.formFactor === PlasmaCore.Types.Vertical ? width : height
        Layout.minimumWidth: Math.round(thick * 1.0)
        Layout.preferredWidth: Math.round(thick * 1.0)
        Layout.maximumWidth: Math.round(thick * 1.0)
        hoverEnabled: true
        acceptedButtons: Qt.LeftButton | Qt.MiddleButton
        cursorShape: Qt.PointingHandCursor
        onClicked: (m) => m.button === Qt.MiddleButton ? root.krunner() : root.hub()

        Rectangle {
            id: pill
            anchors.centerIn: parent
            // same footprint as the launcher button (36 round) so both sit on one optical row
            width: Math.min(parent.width - 2, parent.height - 4, 36)
            height: width
            radius: height / 2
            color: m3.containerHigh
            scale: ma.pressed ? 0.92 : 1
            Behavior on scale { NumberAnimation { duration: 220; easing.type: Easing.OutBack; easing.overshoot: 2.4 } }
            Rectangle {
                anchors.fill: parent; radius: parent.radius; color: m3.fgSurface
                opacity: ma.containsMouse ? 0.08 : 0
                Behavior on opacity { NumberAnimation { duration: 200; easing.type: Easing.OutCubic } }
            }
            Text {
                anchors.centerIn: parent
                anchors.verticalCenterOffset: 0
                text: "G"
                color: m3.fgSurface
                font.family: m3.font
                font.pixelSize: Math.round(pill.height * 0.62)
                font.weight: Font.Bold
            }
        }
    }
}
