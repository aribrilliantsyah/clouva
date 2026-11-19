import QtQuick
// Selectable pill (segmented choices in settings)
Rectangle {
    id: c
    property string text
    property bool on: false
    signal clicked()
    implicitHeight: 30
    implicitWidth: t.implicitWidth + 24
    radius: height / 2
    color: on ? Theme.primaryContainer : ma.containsMouse ? Theme.containerHighest : Theme.containerHigh
    Behavior on color { ColorAnimation { duration: 120 } }
    Txt { id: t; anchors.centerIn: parent; text: c.text; color: c.on ? Theme.fgOnContainer : Theme.fg; font.pixelSize: 12 }
    MouseArea { id: ma; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: c.clicked() }
}
