import QtQuick
import QtQuick.Effects
// Floating card used by every bar popup. Sizes itself to its content.
Item {
    id: p
    default property alias content: inner.data
    property real padding: 14
    property real contentW: 360
    property real contentH: inner.childrenRect.height
    implicitWidth: contentW + padding * 2
    implicitHeight: inner.childrenRect.height + padding * 2
    Rectangle {
        id: bg
        anchors.fill: parent
        radius: 24
        color: Theme.alpha(Theme.container, Cfg.get("popupOpacity"))
        border.width: 1; border.color: Theme.outline
        layer.enabled: true
        layer.effect: MultiEffect { shadowEnabled: true; shadowColor: Qt.rgba(0, 0, 0, Theme.dark ? 0.55 : 0.28); shadowBlur: 0.9; shadowVerticalOffset: 6; blurMax: 36 }
    }
    Item {
        id: inner
        x: p.padding; y: p.padding
        width: p.contentW
        height: childrenRect.height
    }
}
