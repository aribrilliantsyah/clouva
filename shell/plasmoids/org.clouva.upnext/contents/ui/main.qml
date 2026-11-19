import QtQuick
import QtQuick.Layouts
import QtQuick.Shapes
import QtQuick.Effects
import QtQuick.Controls as QQC2
import org.kde.plasma.plasmoid
import org.kde.plasma.core as PlasmaCore
import org.kde.kirigami as Kirigami

// "Up next" — Clouva agenda card: scalloped photo, next events, recent files, 3 actions.
PlasmoidItem {
    id: root
    M3 { id: m3 }
    Runner { id: sh }
    preferredRepresentation: fullRepresentation
    Plasmoid.backgroundHints: PlasmaCore.Types.NoBackground

    property var recent: []
    property var events: []
    property string image: ""

    function refresh() {
        sh.run("clouva-info all", (c, out) => {
            try {
                const r = JSON.parse(out)
                recent = r.items.slice(0, 2)
                events = r.events
                image = r.image
            } catch (e) {}
        })
    }
    Component.onCompleted: refresh()
    Timer { interval: 5 * 60 * 1000; running: true; repeat: true; onTriggered: root.refresh() }

    function iconFor(name) {
        const n = name.toLowerCase()
        if (/\.(png|jpe?g|webp|gif|svg)$/.test(n)) return "image-x-generic"
        if (/\.(pdf)$/.test(n)) return "application-pdf"
        if (/\.(docx?|odt|md|txt)$/.test(n)) return "x-office-document"
        if (/\.(xlsx?|ods|csv)$/.test(n)) return "x-office-spreadsheet"
        if (/\.(sh|py|js|ts|qml)$/.test(n)) return "text-x-script"
        return "text-x-generic"
    }

    fullRepresentation: Item {
        Layout.minimumWidth: 220
        Layout.preferredWidth: 236
        Layout.minimumHeight: 330
        Layout.preferredHeight: 340

        component RoundAction: Rectangle {
            id: ra
            property string icon
            property string tip
            signal clicked()
            implicitWidth: 40; implicitHeight: 40; radius: height / 2
            color: m3.containerHigh
            scale: ma.pressed ? 0.94 : 1
            Behavior on scale { NumberAnimation { duration: 160; easing.type: Easing.OutCubic } }
            Rectangle { anchors.fill: parent; radius: parent.radius; color: m3.fgSurface   // M3 state layer: hover 8% / press 12%
                        opacity: ma.pressed ? 0.12 : ma.containsMouse ? 0.08 : 0
                        Behavior on opacity { NumberAnimation { duration: 150 } } }
            MaskIcon { anchors.centerIn: parent; width: 20; height: 20; source: ra.icon; isMask: true; color: m3.fgSurface }
            MouseArea { id: ma; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: ra.clicked() }
            Tip { shown: ma.containsMouse; text: tip }
        }

        Card {
            
            anchors.fill: parent
            anchors.margins: 6
            padding: 12

            ColumnLayout {
                anchors.fill: parent
                spacing: 6

                Item {
                    Layout.fillWidth: true
                    implicitHeight: 24
                    Text {
                        anchors.centerIn: parent
                        text: i18n("Up next")
                        color: m3.fgSurfaceVariant
                        font.family: m3.font; font.pixelSize: 12; font.weight: Font.Medium
                    }
                    MaskIcon {
                        id: rf
                        anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter
                        width: 18; height: 18
                        source: "view-refresh-symbolic"; isMask: true; color: m3.fgSurfaceVariant
                        RotationAnimation on rotation { id: spin; running: false; from: 0; to: 360; duration: 600; easing.type: Easing.OutCubic }
                        MouseArea { anchors.fill: parent; anchors.margins: -6; cursorShape: Qt.PointingHandCursor
                                    onClicked: { spin.restart(); root.refresh() } }
                    }
                }

                // scalloped photo (12-lobe "cookie" like Clouva)
                Item {
                    id: pslot
                    Layout.alignment: Qt.AlignHCenter
                    Layout.fillHeight: true
                    Layout.minimumHeight: 56
                    Layout.preferredHeight: 100
                    Layout.maximumHeight: 100
                    implicitWidth: 100
                    // art box 116px scaled into whatever height the slot gets, so nothing can push the buttons out of the card
                    Item {
                    id: pbox; width: 116; height: 116; anchors.centerIn: parent
                    scale: Math.min(100, pslot.height) / 116
                    Image {
                        id: photo
                        anchors.fill: parent
                        source: root.image ? "file://" + root.image : ""
                        sourceSize: Qt.size(240, 240)
                        fillMode: Image.PreserveAspectCrop
                        asynchronous: true
                        visible: false
                    }
                    Rectangle { id: fallback; anchors.fill: parent; color: m3.primaryContainer; visible: false }
                    Item {
                        id: maskItem
                        anchors.fill: parent
                        layer.enabled: true
                        visible: false
                        Shape {
                            anchors.fill: parent
                            preferredRendererType: Shape.CurveRenderer
                            ShapePath {
                                fillColor: "white"; strokeColor: "transparent"
                                PathPolyline {
                                    path: {
                                        const pts = [], n = 12, cx = 58, cy = 58, R = 54, a = 4.2
                                        for (let i = 0; i <= 360; i += 2) {
                                            const t = i * Math.PI / 180
                                            const r = R - a + a * Math.cos(n * t)
                                            pts.push(Qt.point(cx + r * Math.cos(t), cy + r * Math.sin(t)))
                                        }
                                        return pts
                                    }
                                }
                            }
                        }
                    }
                    MultiEffect {
                        anchors.fill: parent
                        source: photo.status === Image.Ready ? photo : fallback
                        maskEnabled: true
                        maskSource: maskItem
                        maskThresholdMin: 0.5
                        maskSpreadAtMin: 1.0
                        // gentle breathing on load
                        scale: photo.status === Image.Ready ? 1 : 0.9
                        Behavior on scale { NumberAnimation { duration: 420; easing.type: Easing.OutBack } }
                    }
                    }
                }

                // events
                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 0
                    Text {
                        Layout.fillWidth: true
                        horizontalAlignment: Text.AlignHCenter
                        text: root.events.length ? root.events[0].title : i18n("No events")
                        color: m3.fgSurface
                        font.family: m3.font; font.pixelSize: 15; font.weight: Font.Medium
                        elide: Text.ElideRight
                    }
                    Text {
                        Layout.fillWidth: true
                        horizontalAlignment: Text.AlignHCenter
                        text: root.events.length ? root.events[0].time : i18n("for the next 7 days")
                        color: m3.fgSurfaceVariant
                        font.family: m3.font; font.pixelSize: 12
                        elide: Text.ElideRight
                    }
                }

                Text {
                    Layout.fillWidth: true
                    horizontalAlignment: Text.AlignHCenter
                    Layout.topMargin: 2
                    visible: root.recent.length > 0
                    text: i18n("Recent")
                    color: m3.fgSurfaceVariant
                    font.family: m3.font; font.pixelSize: 12; font.weight: Font.Medium
                }
                Repeater {
                    model: root.recent
                    delegate: Rectangle {
                        required property var modelData
                        Layout.fillWidth: true
                        implicitHeight: 36
                        radius: 18
                        color: m3.containerHigh
                        Rectangle { anchors.fill: parent; radius: parent.radius; color: m3.fgSurface
                                    opacity: rma.pressed ? 0.12 : rma.containsMouse ? 0.06 : 0
                                    Behavior on opacity { NumberAnimation { duration: 180 } } }
                        scale: rma.pressed ? 0.97 : 1
                        Behavior on scale { NumberAnimation { duration: 200; easing.type: Easing.OutBack } }
                        RowLayout {
                            anchors.fill: parent; anchors.leftMargin: 6; anchors.rightMargin: 14
                            spacing: 8
                            Rectangle {
                                implicitWidth: 24; implicitHeight: 24; radius: 12
                                color: m3.primaryContainer
                                MaskIcon { anchors.centerIn: parent; width: 14; height: 14
                                                source: root.iconFor(modelData.name) + "-symbolic"
                                                fallback: "document-symbolic"
                                                isMask: true; color: m3.fgPrimaryContainer }
                            }
                            Text {
                                Layout.fillWidth: true
                                Layout.alignment: Qt.AlignVCenter
                                verticalAlignment: Text.AlignVCenter
                                text: modelData.name
                                elide: Text.ElideMiddle
                                color: m3.fgSurface
                                font.family: m3.font; font.pixelSize: 12
                            }
                        }
                        MouseArea { id: rma; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                                    onClicked: Qt.openUrlExternally(modelData.url) }
                    }
                }

                RowLayout {
                    Layout.alignment: Qt.AlignHCenter
                    Layout.topMargin: 4
                    Layout.bottomMargin: 2
                    spacing: 16
                    RoundAction { icon: "file:///usr/share/icons/breeze/actions/22/view-calendar-symbolic.svg"; tip: i18n("Calendar")
                                  onClicked: sh.run("merkuro-calendar || korganizer", null) }
                    RoundAction { icon: "file:///usr/share/icons/breeze/actions/22/document-edit-symbolic.svg"; tip: i18n("New note")
                                  onClicked: sh.run("clouva-notes write new " + sh.q(Qt.btoa("# New note\n")) + " >/dev/null; xdg-open \"$HOME/Documents/Clouva Notes\"", null) }
                    RoundAction { icon: "file:///usr/share/icons/breeze/actions/22/document-open-recent-symbolic.svg"; tip: i18n("Recent files")
                                  onClicked: sh.run("dolphin recentlyused:/files/", null) }
                }
            }
        }
    }
}
