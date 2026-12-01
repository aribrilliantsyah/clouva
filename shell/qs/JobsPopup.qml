import QtQuick
import QtQuick.Layouts

Popup {
    id: p
    contentW: 380
    Column {
        width: p.contentW; spacing: 8
        RowLayout {
            width: parent.width
            Txt { text: "File transfers" + (Jobs.count > 0 ? "  ·  " + Jobs.count : ""); font.pixelSize: 18; font.weight: Font.Medium; Layout.fillWidth: true }
            Txt { visible: Jobs.count > 1; text: Jobs.rate(Jobs.speed); variant: true; font.features: { "tnum": 1 } }
        }
        Item {
            width: parent.width; height: 120; visible: !Jobs.any
            Column { anchors.centerIn: parent; spacing: 8
                Icon { anchors.horizontalCenter: parent.horizontalCenter; src: Qt.resolvedUrl("glyphs/transfer.svg"); size: 36; color: Theme.fgDim }
                Txt { text: "No transfers running"; variant: true } }
        }
        Repeater {
            model: Jobs.list
            delegate: Rectangle {
                id: card
                required property var modelData
                readonly property bool run: modelData.state === "run"
                readonly property bool known: modelData.total > 0
                width: p.contentW; height: col.implicitHeight + 24; radius: 18
                color: Theme.containerHigh
                ColumnLayout {
                    id: col
                    anchors.fill: parent; anchors.margins: 12; spacing: 5
                    RowLayout {
                        Layout.fillWidth: true
                        Txt { text: card.modelData.title || "Working"; font.pixelSize: 12; variant: true; Layout.fillWidth: true }
                        Txt { text: card.modelData.state === "done" ? "Done" : card.modelData.state === "error" ? "Failed" : card.modelData.suspended ? "Paused" : (card.run && card.modelData.done === 0 && card.modelData.speed === 0) ? "Waiting" : ""
                              font.pixelSize: 12; color: card.modelData.state === "error" ? Theme.error : Theme.primary; visible: text !== "" }
                    }
                    Txt { text: Jobs.base(card.modelData.dst || card.modelData.src) || "…"; Layout.fillWidth: true }
                    Txt { visible: text !== ""; text: Jobs.dirOf(card.modelData.dst); font.pixelSize: 11; variant: true; Layout.fillWidth: true; elide: Text.ElideMiddle }
                    Rectangle {   // progress track; unknown total = sliding stripe
                        Layout.fillWidth: true; height: 6; radius: 3; clip: true
                        color: Theme.alpha(Theme.fg, 0.12)
                        Rectangle {
                            visible: card.known || !card.run
                            height: parent.height; radius: 3; color: card.modelData.state === "error" ? Theme.error : Theme.primary
                            width: parent.width * (card.known ? Math.min(1, card.modelData.done / card.modelData.total) : 1)
                            Behavior on width { NumberAnimation { duration: 300 } }
                        }
                        Rectangle {
                            id: slider
                            visible: card.run && !card.known
                            width: parent.width * 0.3; height: parent.height; radius: 3; color: Theme.primary
                            SequentialAnimation on x { running: slider.visible; loops: Animation.Infinite
                                NumberAnimation { from: -slider.width; to: slider.parent.width; duration: 1400; easing.type: Easing.InOutSine } }
                        }
                    }
                    RowLayout {
                        Layout.fillWidth: true
                        Txt { font.pixelSize: 12; variant: true; font.features: { "tnum": 1 }
                              text: Jobs.bytes(card.modelData.done) + (card.known ? " / " + Jobs.bytes(card.modelData.total) : "")
                                    + (card.modelData.files > 0 ? "  ·  " + card.modelData.files + (card.modelData.filesTotal > 0 ? "/" + card.modelData.filesTotal : "") + " files" : "") }
                        Item { Layout.fillWidth: true }
                        Txt { font.pixelSize: 12; variant: true; font.features: { "tnum": 1 }; visible: card.run
                              text: Jobs.rate(card.modelData.speed) + (Jobs.eta(card.modelData) ? "  ·  " + Jobs.eta(card.modelData) + " left" : "  ·  " + Jobs.dur(card.modelData.elapsed)) }
                    }
                }
            }
        }
    }
}
