import QtQuick
import QtQuick.Window
import QtQuick.Controls.Basic
import QtQuick.Layouts
import QtQuick.Effects
import QtQuick.Shapes

// Clouva wallpaper picker. Backend = clouva-wallpaper (bridge); the reveal animation is
// clouva-themefade (circle from the clicked card). Colours follow the live Material You scheme.
Window {
    id: win
    width: 780
    height: Math.min(600, Screen.height - 80)
    visible: true
    color: "transparent"
    flags: Qt.FramelessWindowHint | Qt.WindowStaysOnTopHint | Qt.Dialog
    title: "Wallpaper"
    x: Math.round((Screen.width - width) / 2)
    y: Math.round((Screen.height - height) / 2)

    // ---------- palette (same derivation as the Clouva hub) ----------
    readonly property var c: bridge.colors
    function mix(a, b, t) { return Qt.rgba(a.r + (b.r - a.r) * t, a.g + (b.g - a.g) * t, a.b + (b.b - a.b) * t, 1) }
    function fga(a) { return Qt.rgba(fg.r, fg.g, fg.b, a) }
    readonly property color bg: c.bg
    readonly property color fg: c.fg
    readonly property color primary: c.primary
    readonly property bool dark: (bg.r * 0.299 + bg.g * 0.587 + bg.b * 0.114) < 0.5
    readonly property color surface: mix(bg, primary, dark ? 0.14 : 0.08)
    readonly property color high: mix(bg, primary, dark ? 0.26 : 0.18)
    readonly property color pc: dark ? primary : mix(primary, bg, 0.6)
    readonly property color onPc: dark ? c.onPrimary : mix(primary, "#000000", 0.55)
    readonly property string ff: "Roboto Flex"

    function hide() { win.visible = false }
    Connections {
        target: bridge
        function onToggleRequested() { win.visible = !win.visible; if (win.visible) { win.raise(); win.requestActivate() } }
    }
    onActiveChanged: if (!active && !bridge.busy && visible) hideTimer.restart(); else hideTimer.stop()
    Timer { id: hideTimer; interval: 250; onTriggered: win.hide() }

    Item {
        id: root
        anchors.fill: parent
        focus: true
        Keys.onEscapePressed: win.hide()

        // card
        Rectangle {
            id: card
            anchors.fill: parent
            anchors.margins: 14
            radius: 28
            color: win.bg
            Behavior on color { ColorAnimation { duration: 300 } }
            border.color: win.fga(0.10); border.width: 1
            layer.enabled: true
            layer.effect: MultiEffect {
                shadowEnabled: true
                shadowColor: "#000000"
                shadowOpacity: 0.22
                shadowBlur: 0.8
                shadowVerticalOffset: 4
            }

            ColumnLayout {
                anchors.fill: parent
                anchors.margins: 22
                spacing: 14

                RowLayout {
                    Layout.fillWidth: true
                    spacing: 12
                    ColumnLayout {
                        spacing: 0
                        Text {
                            text: "Wallpaper"
                            color: win.fg
                            font.family: win.ff; font.pixelSize: 24; font.weight: Font.Medium
                        }
                        Text {
                            text: bridge.busy ? "Applying and matching colours..." : bridge.summary
                            color: win.fga(0.62)
                            font.family: win.ff; font.pixelSize: 13
                        }
                    }
                    Item { Layout.fillWidth: true }
                    // target toggles: desktop / lockscreen / SDDM (only SDDM asks for the admin password)
                    Rectangle {
                        Layout.preferredHeight: 40
                        Layout.preferredWidth: scopeRow.implicitWidth + 8
                        radius: 20
                        color: win.surface
                        opacity: bridge.busy ? 0.5 : 1
                        Row {
                            id: scopeRow
                            anchors.centerIn: parent
                            spacing: 2
                            Repeater {
                                model: [{k: "desktop", t: "Desktop"}, {k: "lock", t: "Lockscreen"}, {k: "sddm", t: "SDDM \uD83D\uDD12"}]
                                delegate: Rectangle {
                                    height: 32; width: lbl.implicitWidth + 24; radius: 16
                                    readonly property bool on: bridge.targets.indexOf(modelData.k) >= 0
                                    color: on ? win.pc : (sma.containsMouse ? win.high : "transparent")
                                    Text { id: lbl; anchors.centerIn: parent; text: modelData.t
                                           color: parent.on ? win.onPc : win.fga(0.8)
                                           font.family: win.ff; font.pixelSize: 13; font.weight: Font.Medium }
                                    MouseArea { id: sma; anchors.fill: parent; hoverEnabled: true; enabled: !bridge.busy
                                                cursorShape: Qt.PointingHandCursor; onClicked: bridge.setTarget(modelData.k, !parent.on) }
                                }
                            }
                        }
                    }
                    // add button
                    Rectangle {
                        id: addBtn
                        Layout.preferredHeight: 40
                        Layout.preferredWidth: addRow.implicitWidth + 28
                        radius: 20
                        color: addMa.containsMouse ? Qt.darker(win.pc, 1.05) : win.pc
                        opacity: bridge.busy ? 0.5 : 1
                        Row {
                            id: addRow
                            anchors.centerIn: parent
                            spacing: 8
                            Text { text: "+"; color: win.onPc; font.family: win.ff; font.pixelSize: 20; font.weight: Font.Medium
                                   anchors.verticalCenter: parent.verticalCenter }
                            Text { text: "Add"; color: win.onPc; font.family: win.ff; font.pixelSize: 14; font.weight: Font.Medium
                                   anchors.verticalCenter: parent.verticalCenter }
                        }
                        MouseArea { id: addMa; anchors.fill: parent; hoverEnabled: true; enabled: !bridge.busy
                                    cursorShape: Qt.PointingHandCursor; onClicked: bridge.addDialog() }
                    }
                    Rectangle {
                        Layout.preferredHeight: 40; Layout.preferredWidth: 40; radius: 20
                        color: closeMa.containsMouse ? win.high : "transparent"
                        Text { anchors.centerIn: parent; text: "\u2715"; color: win.fga(0.7); font.pixelSize: 15 }
                        MouseArea { id: closeMa; anchors.fill: parent; hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor; onClicked: win.hide() }
                    }
                }

                GridView {
                    id: grid
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    clip: true
                    model: bridge.items
                    readonly property int cols: 3
                    cellWidth: Math.floor(width / cols)
                    cellHeight: Math.round(cellWidth * 0.66) + 34
                    boundsBehavior: Flickable.StopAtBounds
                    ScrollBar.vertical: ScrollBar { policy: ScrollBar.AsNeeded }

                    delegate: Item {
                        id: cell
                        width: grid.cellWidth; height: grid.cellHeight
                        readonly property bool selected: {
                            var cur = bridge.current.replace(/\/$/, "")
                            var t = modelData.target.replace(/\/$/, "")
                            return cur === t || cur.indexOf(t + "/") === 0
                        }
                        Item {
                            anchors.fill: parent
                            anchors.margins: 6

                            Rectangle {
                                id: frame
                                width: parent.width
                                height: Math.round(parent.width * 0.62)
                                radius: 18
                                color: win.high
                                border.width: cell.selected ? 3 : 0
                                border.color: win.primary
                                scale: ma.pressed ? 0.97 : (ma.containsMouse ? 1.015 : 1)
                                Behavior on scale { NumberAnimation { duration: 140; easing.type: Easing.OutCubic } }

                                Item {
                                    id: imgBox
                                    anchors.fill: parent
                                    anchors.margins: cell.selected ? 4 : 0
                                    Behavior on anchors.margins { NumberAnimation { duration: 140 } }

                                    // content: light image, plus (dual packs) dark image in the lower-right triangle
                                    Item {
                                        id: content
                                        anchors.fill: parent
                                        visible: false
                                        layer.enabled: true
                                        Image {
                                            anchors.fill: parent
                                            source: "file://" + modelData.thumb
                                            sourceSize.width: 520
                                            fillMode: Image.PreserveAspectCrop
                                            asynchronous: true
                                        }
                                        Item {
                                            id: darkHalf
                                            anchors.fill: parent
                                            visible: false
                                            layer.enabled: true
                                            Image {
                                                anchors.fill: parent
                                                source: modelData.dual ? "file://" + modelData.thumbDark : ""
                                                sourceSize.width: 520
                                                fillMode: Image.PreserveAspectCrop
                                                asynchronous: true
                                            }
                                        }
                                        Item {
                                            id: triMask
                                            anchors.fill: parent
                                            visible: false
                                            layer.enabled: true
                                            Shape {
                                                anchors.fill: parent
                                                preferredRendererType: Shape.CurveRenderer
                                                ShapePath {
                                                    fillColor: "#ffffff"; strokeColor: "transparent"
                                                    startX: triMask.width; startY: 0
                                                    PathLine { x: triMask.width; y: triMask.height }
                                                    PathLine { x: 0; y: triMask.height }
                                                    PathLine { x: triMask.width; y: 0 }
                                                }
                                            }
                                        }
                                        MultiEffect {
                                            anchors.fill: parent
                                            visible: modelData.dual
                                            source: darkHalf
                                            maskEnabled: true
                                            maskSource: triMask
                                        }
                                    }
                                    Rectangle { id: mask; anchors.fill: parent; radius: frame.radius - (cell.selected ? 4 : 0)
                                                visible: false; layer.enabled: true }
                                    MultiEffect {
                                        anchors.fill: parent
                                        source: content
                                        maskEnabled: true
                                        maskSource: mask
                                    }
                                    // light / dark badges
                                    Rectangle {
                                        visible: modelData.dual
                                        width: 24; height: 24; radius: 12
                                        x: 10; y: 10
                                        color: Qt.rgba(1, 1, 1, 0.88)
                                        Text { anchors.centerIn: parent; text: "\u2600"; color: "#8a6100"; font.pixelSize: 14 }
                                    }
                                    Rectangle {
                                        visible: modelData.dual
                                        width: 24; height: 24; radius: 12
                                        x: parent.width - 34; y: parent.height - 34
                                        color: Qt.rgba(0, 0, 0, 0.62)
                                        Text { anchors.centerIn: parent; text: "\u263E"; color: "#ffffff"; font.pixelSize: 14 }
                                    }
                                }
                                // selected check badge
                                Rectangle {
                                    visible: cell.selected
                                    width: 26; height: 26; radius: 13
                                    color: win.primary
                                    anchors.right: parent.right; anchors.top: parent.top; anchors.margins: 10
                                    Text { anchors.centerIn: parent; text: "\u2713"; color: win.c.onPrimary
                                           font.pixelSize: 15; font.weight: Font.Bold }
                                }
                                MouseArea {
                                    id: ma
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    enabled: !bridge.busy
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: function (m) {
                                        var p = ma.mapToItem(null, m.x, m.y)
                                        bridge.apply(modelData.target, win.x + p.x, win.y + p.y)
                                    }
                                }
                            }
                            Text {
                                anchors.top: frame.bottom; anchors.topMargin: 7
                                width: parent.width
                                text: modelData.name
                                elide: Text.ElideRight
                                horizontalAlignment: Text.AlignHCenter
                                color: cell.selected ? win.fg : win.fga(0.72)
                                font.family: win.ff; font.pixelSize: 13
                                font.weight: cell.selected ? Font.Medium : Font.Normal
                            }
                        }
                    }
                }
            }

            // drop image files anywhere to add them
            DropArea {
                anchors.fill: parent
                keys: ["text/uri-list"]
                onDropped: function (d) { if (d.hasUrls) bridge.addFiles(d.urls) }
            }
        }
    }
}
