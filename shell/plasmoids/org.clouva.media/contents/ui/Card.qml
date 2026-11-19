import QtQuick
import QtQuick.Layouts
import QtQuick.Effects
import org.kde.kirigami as Kirigami

// Shared M3 desktop card: tonal surface, radius m3.radiusCard, soft elevation shadow.
Item {
    id: card
    M3 { id: m3 }
    property color color: m3.container
    property real radius: m3.radiusCard
    default property alias content: inner.data
    property real padding: m3.cardPadding

    Rectangle {
        id: bg
        anchors.fill: parent
        radius: card.radius
        color: card.color
        visible: false
    }
    MultiEffect {
        source: bg
        anchors.fill: bg
        shadowEnabled: true
        // tight, symmetric shadow: stays within ~10px of the card edge, follows the radius
        shadowColor: Qt.rgba(0, 0, 0, m3.dark ? 0.40 : 0.20)
        shadowBlur: 0.7
        shadowVerticalOffset: 2
        shadowScale: 1.0
        blurMax: 16
    }
    Item {
        id: inner
        anchors.fill: parent
        anchors.margins: card.padding
    }
}
