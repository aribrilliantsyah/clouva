import QtQuick
Module {
    id: m
    active: Ui.popup === "clip"
    Item {
        readonly property real s: Cfg.get("iconSize") + 1
        implicitWidth: s; implicitHeight: s
        Icon { anchors.centerIn: parent; size: parent.s; color: m.fg; src: Qt.resolvedUrl("glyphs/clipboard.svg") }
    }
    onClicked: Ui.toggle("clip", m)
}
