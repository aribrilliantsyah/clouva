import QtQuick
import QtQuick.Effects
import QtQuick.Controls as QQC2

// Clouva tooltip: M3 plain tooltip (inverse surface, r8) with a *rounded* soft shadow.
// The stock QQC2 attached ToolTip draws a desktop-style box; use this instead:
//   Tip { shown: ma.containsMouse; text: "Settings" }
QQC2.ToolTip {
    id: t
    M3 { id: m3 }
    property bool shown: false
    visible: shown && text.length > 0
    delay: 600
    timeout: -1
    popupType: QQC2.Popup.Item
    x: parent ? Math.round((parent.width - width) / 2) : 0
    y: -height - 6
    padding: 0; topPadding: 6; bottomPadding: 6; leftPadding: 10; rightPadding: 10
    margins: 4
    readonly property color bgc: m3.dark ? "#e4e2e6" : "#303034"
    contentItem: Text {
        text: t.text
        color: m3.dark ? "#1b1b1f" : "#f2f0f4"
        font.family: m3.font; font.pixelSize: 12; font.weight: Font.Medium
    }
    background: Item {
        Rectangle { id: bgr; anchors.fill: parent; radius: 8; color: t.bgc; visible: false }
        MultiEffect {
            source: bgr; anchors.fill: bgr
            shadowEnabled: true
            shadowColor: Qt.rgba(0, 0, 0, 0.25)
            shadowBlur: 0.6; shadowVerticalOffset: 2; blurMax: 16
        }
    }
    enter: Transition { NumberAnimation { property: "opacity"; from: 0; to: 1; duration: 150 } }
    exit: Transition { NumberAnimation { property: "opacity"; from: 1; to: 0; duration: 120 } }
}
