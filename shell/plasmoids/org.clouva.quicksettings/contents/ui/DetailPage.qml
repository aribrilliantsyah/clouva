import QtQuick
import QtQuick.Layouts
import QtQuick.Controls as QQC2

// Quick Settings sub-page (Clouva style): back · title · switch, list, footer link.
ColumnLayout {
    id: page
    M3 { id: m3 }
    property string title
    property string subtitle: ""
    property bool checked: false
    property bool busy: false
    property string footerText: ""
    property alias model: list.model
    property alias delegate: list.delegate
    property string emptyText: ""
    readonly property bool scrollGutter: list.contentHeight > 336 - 8 + 1
    signal back()
    signal switched()
    signal footerClicked()
    spacing: 8

    RowLayout {
        Layout.fillWidth: true
        spacing: 8
        Rectangle {
            implicitWidth: 36; implicitHeight: 36; radius: 18
            color: backMa.containsMouse ? m3.alpha(m3.fgSurface, 0.08) : "transparent"
            MaskIcon { anchors.centerIn: parent; width: 18; height: 18
                       source: "go-previous-symbolic"; isMask: true; color: m3.fgSurface }
            MouseArea { id: backMa; anchors.fill: parent; hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor; onClicked: page.back() }
        }
        ColumnLayout {
            Layout.fillWidth: true
            spacing: 0
            Text { text: page.title; color: m3.fgSurface
                   font.family: m3.font; font.pixelSize: 16; font.weight: Font.Medium }
            Text { visible: text.length > 0; text: page.subtitle; color: m3.fgSurfaceVariant
                   font.family: m3.font; font.pixelSize: 11; elide: Text.ElideRight; Layout.fillWidth: true }
        }
        // M3 switch
        Rectangle {
            id: sw
            implicitWidth: 52; implicitHeight: 32; radius: 16
            color: page.checked ? m3.primary : m3.containerHighest
            border.width: page.checked ? 0 : 2
            border.color: m3.alpha(m3.fgSurface, 0.45)
            Behavior on color { ColorAnimation { duration: 180 } }
            Rectangle {
                width: page.checked ? 24 : 16; height: width; radius: width / 2
                anchors.verticalCenter: parent.verticalCenter
                x: page.checked ? parent.width - width - 4 : 8
                color: page.checked ? m3.fgPrimary : m3.alpha(m3.fgSurface, 0.6)
                Behavior on x { NumberAnimation { duration: 200; easing.type: Easing.OutCubic } }
                Behavior on width { NumberAnimation { duration: 200; easing.type: Easing.OutCubic } }
            }
            MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: page.switched() }
        }
    }

    // indeterminate scan bar
    Item {
        Layout.fillWidth: true
        implicitHeight: 3
        clip: true
        opacity: page.busy ? 1 : 0
        Behavior on opacity { NumberAnimation { duration: 200 } }
        Rectangle { anchors.fill: parent; radius: 1.5; color: m3.alpha(m3.primary, 0.20) }
        Rectangle {
            id: bar; width: parent.width * 0.3; height: 3; radius: 1.5; color: m3.primary
            NumberAnimation on x { running: page.busy; loops: Animation.Infinite
                                   from: -bar.width; to: bar.parent.width; duration: 1100 }
        }
    }

    Rectangle {
        Layout.fillWidth: true
        implicitHeight: Math.min(Math.max(list.contentHeight, 56), 336) + 8
        radius: 20
        color: m3.container
        // scrollbar lives in its own gutter so it never overlaps rows
        ListView {
            id: list
            anchors.fill: parent
            anchors.margins: 4
            anchors.rightMargin: page.scrollGutter ? 14 : 4
            clip: true
            spacing: 2
            boundsBehavior: Flickable.StopAtBounds
            QQC2.ScrollBar.vertical: QQC2.ScrollBar {
                id: sb
                parent: list.parent
                anchors.top: list.top; anchors.bottom: list.bottom
                anchors.right: parent.right; anchors.rightMargin: 4
                width: 6
                policy: page.scrollGutter ? QQC2.ScrollBar.AlwaysOn : QQC2.ScrollBar.AlwaysOff
                padding: 0
                background: null
                contentItem: Rectangle {
                    implicitWidth: 6; radius: 3
                    color: m3.alpha(m3.fgSurface, sb.pressed ? 0.45 : 0.28)
                }
            }
        }
        Text {
            anchors.centerIn: parent
            visible: list.count === 0 || list.contentHeight < 4
            text: page.emptyText
            color: m3.fgSurfaceVariant
            font.family: m3.font; font.pixelSize: 12
        }
    }

    Rectangle {
        visible: page.footerText.length > 0
        Layout.alignment: Qt.AlignRight
        implicitHeight: 36; implicitWidth: ft.implicitWidth + 32; radius: 18
        color: ftMa.containsMouse ? m3.alpha(m3.primary, 0.10) : "transparent"
        border.width: 1; border.color: m3.alpha(m3.fgSurface, 0.25)
        Text { id: ft; anchors.centerIn: parent; text: page.footerText; color: m3.primary
               font.family: m3.font; font.pixelSize: 13; font.weight: Font.Medium }
        MouseArea { id: ftMa; anchors.fill: parent; hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor; onClicked: page.footerClicked() }
    }
}
