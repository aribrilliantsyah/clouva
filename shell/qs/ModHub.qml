import QtQuick
Module {
    id: m
    implicitWidth: implicitHeight
    Item {
        implicitWidth: Cfg.get("iconSize") + 2; implicitHeight: implicitWidth
        Icon { anchors.centerIn: parent; src: Qt.resolvedUrl("glyphs/hub.svg"); size: parent.implicitWidth; color: m.fg }
    }
    onClicked: (e) => { if (e.button === Qt.RightButton) Ui.settingsOpen = true; else Sys.open("clouva-ask") }
}
