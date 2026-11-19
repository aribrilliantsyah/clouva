import QtQuick
import QtQuick.Layouts
import org.kde.plasma.plasmoid
import org.kde.plasma.core as PlasmaCore
import org.kde.kirigami as Kirigami

// Clouva weather card: city, condition, big temperature, feels-like, hi/lo, 3 hourly slots.
// Data: clouva-info weather (wttr.in, cached 20 min). Set CLOUVA_WEATHER_LOCATION to pin a city.
PlasmoidItem {
    id: root
    M3 { id: m3 }
    Runner { id: sh }
    preferredRepresentation: fullRepresentation
    Plasmoid.backgroundHints: PlasmaCore.Types.NoBackground

    property var w: ({ ok: false })
    function refresh() {
        sh.run("clouva-info weather", (c, out) => { try { w = JSON.parse(out) } catch (e) {} })
    }
    Component.onCompleted: refresh()
    Timer { interval: 20 * 60 * 1000; running: true; repeat: true; onTriggered: root.refresh() }

    fullRepresentation: Item {
        Layout.minimumWidth: 250
        Layout.preferredWidth: 272
        Layout.minimumHeight: 176
        Layout.preferredHeight: 188

        Card {
            anchors.fill: parent
            anchors.margins: 6
            padding: 14

            MouseArea {
                anchors.fill: parent
                cursorShape: Qt.PointingHandCursor
                onClicked: Qt.openUrlExternally("https://wttr.in/" + (root.w.city || ""))
            }

            ColumnLayout {
                anchors.fill: parent
                spacing: 2
                opacity: root.w.ok ? 1 : 0.6
                Behavior on opacity { NumberAnimation { duration: 300 } }

                RowLayout {
                    Layout.fillWidth: true
                    spacing: 8
                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 0
                        Text { text: root.w.city || i18n("Weather"); color: m3.fgSurface
                               font.family: m3.font; font.pixelSize: 12; font.weight: Font.Medium
                               elide: Text.ElideRight; Layout.fillWidth: true }
                        RowLayout {
                            Layout.fillWidth: true
                            spacing: 6
                            Kirigami.Icon { Layout.alignment: Qt.AlignTop; implicitWidth: 22; implicitHeight: 22; source: root.w.icon || "weather-none-available" }
                            Text { Layout.fillWidth: true
                                   text: root.w.desc || (root.w.error ? i18n("Offline") : i18n("Loading…"))
                                   color: m3.fgSurface; font.family: m3.font; font.pixelSize: 14; font.weight: Font.DemiBold
                                   wrapMode: Text.WordWrap; maximumLineCount: 2; elide: Text.ElideRight }
                        }
                        Text { visible: root.w.ok === true; text: i18n("Feels like %1°", root.w.feels)
                               color: m3.fgSurfaceVariant; font.family: m3.font; font.pixelSize: 12 }
                    }
                    Text {
                        Layout.alignment: Qt.AlignTop
                        Layout.topMargin: -4
                        text: root.w.ok ? root.w.temp + "°" : "--"
                        color: m3.fgSurface
                        font.family: m3.font; font.pixelSize: 44; font.weight: Font.Normal
                    }
                }
                Text { visible: root.w.ok === true; text: root.w.hi + "° · " + root.w.lo + "°"
                       color: m3.fgSurfaceVariant; font.family: m3.font; font.pixelSize: 12 }
                Item { Layout.fillHeight: true }
                Row {                      // fixed thirds: RowLayout let the labels collapse onto each other
                    id: hours
                    Layout.fillWidth: true
                    Repeater {
                        model: root.w.next || []
                        delegate: Column {
                            required property var modelData
                            width: hours.width / 3
                            spacing: 2
                            Text { anchors.horizontalCenter: parent.horizontalCenter; text: modelData.t + "°"
                                   color: m3.fgSurface; font.family: m3.font; font.pixelSize: 12; font.weight: Font.Medium }
                            Kirigami.Icon { anchors.horizontalCenter: parent.horizontalCenter
                                            width: 22; height: 22; source: modelData.icon }
                            Text { anchors.horizontalCenter: parent.horizontalCenter; text: modelData.label
                                   color: m3.fgSurfaceVariant; font.family: m3.font; font.pixelSize: 12 }
                        }
                    }
                }
            }
        }
    }
}
