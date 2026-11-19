import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.Widgets

// Theme icon recoloured flat (symbolic icons from Tela-circle ship with fixed fills).
Item {
    id: ic
    property string name
    property color color: Theme.fg
    property real size: 16
    property bool mask: true
    property url src
    implicitWidth: size; implicitHeight: size
    IconImage {
        id: img
        anchors.fill: parent
        source: ic.src.toString() !== "" ? ic.src : ic.name ? Quickshell.iconPath(ic.name, true) : ""
        smooth: true; mipmap: true
        layer.enabled: ic.mask
        layer.effect: MultiEffect { brightness: 1.0; colorization: 1.0; colorizationColor: ic.color }
        // mask=false: layer off, native colours
    }
}
