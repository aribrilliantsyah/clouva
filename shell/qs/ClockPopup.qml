import QtQuick
import QtQuick.Layouts
import Quickshell

Popup {
    id: p
    contentW: 330
    property date shown: new Date()
    SystemClock { id: clk; precision: SystemClock.Seconds }
    readonly property date today: clk.date
    onVisibleChanged: if (visible) shown = new Date()

    function firstDow() { return new Date(shown.getFullYear(), shown.getMonth(), 1).getDay() }  // 0=Sun
    function dim(y, m) { return new Date(y, m + 1, 0).getDate() }
    readonly property int startOff: (firstDow() + 6) % 7   // Monday first

    Column {
        width: p.contentW; spacing: 10
        Column {
            width: parent.width; spacing: 0
            Txt { text: Qt.formatDateTime(p.today, "HH:mm:ss"); font.pixelSize: 38; font.weight: Font.Medium; font.features: { "tnum": 1 } }
            Txt { text: Qt.formatDateTime(p.today, "dddd, d MMMM yyyy"); variant: true; font.pixelSize: 14 }
        }
        RowLayout {
            width: parent.width
            Txt { text: Qt.formatDate(p.shown, "MMMM yyyy"); font.pixelSize: 15; font.weight: Font.DemiBold; Layout.fillWidth: true }
            Repeater {
                model: [{ i: "go-previous-symbolic", d: -1 }, { i: "go-next-symbolic", d: 1 }]
                delegate: Rectangle {
                    required property var modelData
                    width: 30; height: 30; radius: 15
                    color: ma.containsMouse ? Theme.containerHighest : "transparent"
                    Icon { anchors.centerIn: parent; name: modelData.i; size: 14 }
                    MouseArea { id: ma; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                        onClicked: p.shown = new Date(p.shown.getFullYear(), p.shown.getMonth() + modelData.d, 1) }
                }
            }
        }
        Grid {
            columns: 7; width: parent.width
            readonly property real cw: width / 7
            Repeater {
                model: ["Mo", "Tu", "We", "Th", "Fr", "Sa", "Su"]
                delegate: Item { required property string modelData; width: parent.cw; height: 24
                    Txt { anchors.centerIn: parent; text: modelData; variant: true; font.pixelSize: 11 } }
            }
            Repeater {
                model: 42
                delegate: Item {
                    required property int index
                    readonly property int dayN: index - p.startOff + 1
                    readonly property int dm: p.dim(p.shown.getFullYear(), p.shown.getMonth())
                    readonly property bool inMonth: dayN >= 1 && dayN <= dm
                    readonly property bool isToday: inMonth && p.today.getFullYear() === p.shown.getFullYear() && p.today.getMonth() === p.shown.getMonth() && p.today.getDate() === dayN
                    width: parent.cw; height: 36
                    visible: inMonth || index < 35
                    Rectangle { anchors.centerIn: parent; width: 32; height: 32; radius: 16; color: isToday ? Theme.primary : "transparent" }
                    Txt {
                        anchors.centerIn: parent
                        text: inMonth ? dayN : (dayN < 1 ? p.dim(p.shown.getFullYear(), p.shown.getMonth() - 1) + dayN : dayN - dm)
                        color: isToday ? Theme.fgOnPrimary : inMonth ? Theme.fg : Theme.fgDim
                        font.weight: isToday ? Font.Bold : Font.Normal
                    }
                }
            }
        }
        Row {
            spacing: 8
            Chip { text: "Today"; onClicked: p.shown = new Date() }
            Chip { text: "Calendar"; onClicked: { Ui.close(); Sys.open("kalendar || korganizer || gnome-calendar") } }
            Chip { text: "Bar settings"; onClicked: { Ui.close(); Ui.settingsOpen = true } }
        }
    }
}
