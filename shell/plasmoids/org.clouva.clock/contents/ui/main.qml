import QtQuick
import QtQuick.Layouts
import org.kde.plasma.plasmoid
import org.kde.plasma.core as PlasmaCore
import org.kde.kirigami as Kirigami
import org.kde.plasma.workspace.calendar as PlasmaCalendar

// Clouva top-bar clock: "14:08  Fri, Nov 13" at fixed 13px (Plasma's digital clock
// always scales its text to the panel height). Click: month calendar popup.
PlasmoidItem {
    id: root
    M3 { id: m3 }
    preferredRepresentation: compactRepresentation
    Plasmoid.backgroundHints: PlasmaCore.Types.NoBackground
    property date now: new Date()
    Timer {
        interval: 1000; running: true; repeat: true; triggeredOnStart: true
        onTriggered: root.now = new Date()
    }
    readonly property string timeText: Qt.formatTime(now, "HH:mm")
    readonly property string dateText: Qt.formatDate(now, "ddd, d MMM")
    toolTipMainText: Qt.formatDate(now, "dddd, d MMMM yyyy")
    toolTipSubText: Qt.formatTime(now, "HH:mm:ss")

    compactRepresentation: MouseArea {
        id: ma
        Layout.minimumWidth: pill.width + 2
        Layout.preferredWidth: pill.width + 2
        Layout.maximumWidth: pill.width + 2
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: root.expanded = !root.expanded
        Rectangle {
            id: pill
            anchors.centerIn: parent
            height: Math.min(parent.height - 4, 26)
            width: row.implicitWidth + 20
            radius: height / 2
            color: root.expanded ? m3.primaryContainer
                 : (ma.containsMouse ? m3.alpha(m3.fgSurface, 0.08) : "transparent")
            Behavior on color { ColorAnimation { duration: 150 } }
            readonly property color fg: root.expanded ? m3.fgPrimaryContainer : m3.fgSurface
            Row {
                id: row
                anchors.centerIn: parent
                spacing: 10
                Text {
                    text: root.timeText
                    color: pill.fg
                    font.family: m3.font; font.pixelSize: 13; font.weight: Font.Medium
                    font.features: { "tnum": 1 }
                }
                Text {
                    text: root.dateText
                    color: pill.fg
                    font.family: m3.font; font.pixelSize: 13; font.weight: Font.Medium
                }
            }
        }
    }

    fullRepresentation: Item {
        Layout.preferredWidth: 340; Layout.minimumWidth: 340; Layout.maximumWidth: 340
        Layout.preferredHeight: 380; Layout.minimumHeight: 380; Layout.maximumHeight: 380
        ColumnLayout {
            anchors.fill: parent
            anchors.margins: 14
            spacing: 6
            Text {
                text: Qt.formatDate(root.now, "dddd")
                color: m3.fgSurfaceVariant
                font.family: m3.font; font.pixelSize: 13; font.weight: Font.Medium
            }
            Text {
                text: Qt.formatDate(root.now, "d MMMM yyyy")
                color: m3.fgSurface
                font.family: m3.font; font.pixelSize: 22; font.weight: Font.Medium
            }
            PlasmaCalendar.MonthView {
                id: cal
                Layout.fillWidth: true
                Layout.fillHeight: true
                borderOpacity: 0
                today: root.now
            }
        }
        Connections {
            target: root
            function onExpandedChanged() { if (root.expanded) cal.resetToToday() }
        }
    }
}
