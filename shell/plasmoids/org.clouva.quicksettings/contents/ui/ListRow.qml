import QtQuick
import QtQuick.Layouts

// One row in a Quick Settings detail list: icon · title/subtitle · trailing text/action.
Rectangle {
    id: row
    M3 { id: m3 }
    property string icon
    property string title
    property string subtitle: ""
    property bool active: false        // connected / selected
    property bool busy: false          // connecting
    property bool shown: true
    property string trailingIcon: ""
    default property alias extra: extraCol.data
    signal clicked()
    signal trailingClicked()

    width: ListView.view ? ListView.view.width : implicitWidth
    implicitHeight: shown ? Math.max(56, body.implicitHeight + 24) + (extraCol.implicitHeight > 0 ? extraCol.implicitHeight + 8 : 0) : 0
    visible: shown
    radius: 16
    color: active ? m3.primaryContainer : (ma.containsMouse ? m3.alpha(m3.fgSurface, 0.06) : "transparent")
    Behavior on color { ColorAnimation { duration: 160 } }
    readonly property color fg: active ? m3.fgPrimaryContainer : m3.fgSurface

    MouseArea { id: ma; anchors.fill: parent; hoverEnabled: true
                cursorShape: Qt.PointingHandCursor; onClicked: row.clicked() }

    ColumnLayout {
        anchors.fill: parent
        // symmetric 12px inset (row r16 inside list r20 + 4px gutter); trailing 32px button sits flush so icon centre keeps the same optical inset
        anchors.topMargin: 0; anchors.bottomMargin: 0
        anchors.leftMargin: 16
        anchors.rightMargin: row.trailingIcon.length > 0 ? 10 : 16
        spacing: 6
        RowLayout {
            id: body
            Layout.fillWidth: true
            Layout.topMargin: 12; Layout.bottomMargin: extraCol.implicitHeight > 0 ? 0 : 12
            spacing: 12
            MaskIcon { implicitWidth: 20; implicitHeight: 20; source: row.icon; isMask: true; color: row.fg }
            ColumnLayout {
                Layout.fillWidth: true
                spacing: 0
                Text { Layout.fillWidth: true; text: row.title; color: row.fg; elide: Text.ElideRight
                       font.family: m3.font; font.pixelSize: 13
                       font.weight: row.active ? Font.DemiBold : Font.Medium }
                Text { Layout.fillWidth: true; visible: text.length > 0; text: row.subtitle
                       color: m3.alpha(row.fg, 0.70); elide: Text.ElideRight
                       font.family: m3.font; font.pixelSize: 11 }
            }
            Item {
                visible: row.busy
                implicitWidth: 18; implicitHeight: 18
                Rectangle { anchors.fill: parent; radius: 9; color: "transparent"
                            border.width: 2; border.color: m3.alpha(row.fg, 0.2) }
                Rectangle { width: 6; height: 6; radius: 3; color: row.fg; x: 6; y: 0 }
                RotationAnimator on rotation { running: row.busy; from: 0; to: 360; duration: 900; loops: Animation.Infinite }
            }
            Rectangle {
                visible: row.trailingIcon.length > 0
                implicitWidth: 32; implicitHeight: 32; radius: 16
                color: tMa.containsMouse ? m3.alpha(row.fg, 0.10) : "transparent"
                MaskIcon { anchors.centerIn: parent; width: 16; height: 16
                           source: row.trailingIcon; isMask: true; color: row.fg }
                MouseArea { id: tMa; anchors.fill: parent; hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor; onClicked: row.trailingClicked() }
            }
        }
        ColumnLayout { id: extraCol; Layout.fillWidth: true; Layout.bottomMargin: 12; spacing: 6 }
    }
}
