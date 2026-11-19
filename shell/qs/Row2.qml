import QtQuick
import QtQuick.Layouts
// List row: icon, title, subtitle, trailing text; click handler.
Rectangle {
    id: r
    property string icon; property string title; property string sub: ""; property string trail: ""
    property bool on: false
    signal clicked()
    implicitHeight: 48; radius: 24
    color: on ? Theme.primaryContainer : ma.containsMouse ? Theme.containerHighest : "transparent"
    RowLayout {
        anchors.fill: parent; anchors.leftMargin: 14; anchors.rightMargin: 14; spacing: 12
        Icon { name: r.icon; size: 20; color: r.on ? Theme.fgOnContainer : Theme.fg }
        ColumnLayout { Layout.fillWidth: true; spacing: -1
            Txt { text: r.title; Layout.fillWidth: true; color: r.on ? Theme.fgOnContainer : Theme.fg }
            Txt { visible: r.sub !== ""; text: r.sub; variant: true; font.pixelSize: 11; Layout.fillWidth: true } }
        Txt { text: r.trail; variant: true; font.pixelSize: 12 }
    }
    MouseArea { id: ma; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: r.clicked() }
}
