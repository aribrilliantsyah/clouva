import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Widgets
import Quickshell.Services.Notifications

Rectangle {
    id: c
    required property var nt
    property bool toast: false
    property int cardW: 360
    width: cardW
    implicitHeight: col.implicitHeight + 24
    radius: 22
    color: toast ? Theme.container : Theme.containerHigh
    border.width: toast ? 1 : 0; border.color: Theme.outline
    readonly property bool crit: nt && nt.urgency === NotificationUrgency.Critical
    Rectangle { visible: c.crit; width: 4; height: parent.height - 28; radius: 2; x: 6; anchors.verticalCenter: parent.verticalCenter; color: Theme.error }

    ColumnLayout {
        id: col
        x: 14; y: 12; width: parent.width - 28; spacing: 6
        RowLayout {
            Layout.fillWidth: true; spacing: 10
            Item {
                Layout.preferredWidth: 40; Layout.preferredHeight: 40; Layout.alignment: Qt.AlignTop
                Rectangle { anchors.fill: parent; radius: 14; color: Theme.primaryContainer
                    visible: !c.nt || (c.nt.image === "" ) }
                IconImage {
                    anchors.fill: parent
                    source: c.nt ? (c.nt.image !== "" ? c.nt.image : (c.nt.appIcon !== "" ? Quickshell.iconPath(c.nt.appIcon, "dialog-information") : Quickshell.iconPath("dialog-information"))) : ""
                    smooth: true
                    anchors.margins: c.nt && c.nt.image !== "" ? 0 : 7
                }
            }
            ColumnLayout {
                Layout.fillWidth: true; spacing: 1
                RowLayout {
                    Layout.fillWidth: true
                    Txt { text: c.nt ? c.nt.appName : ""; variant: true; font.pixelSize: 11; Layout.fillWidth: true }
                    Rectangle {
                        width: 24; height: 24; radius: 12; color: xma.containsMouse ? Theme.containerHighest : "transparent"
                        Icon { anchors.centerIn: parent; name: "window-close-symbolic"; size: 12 }
                        MouseArea { id: xma; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: c.toast ? Notifs.dismissToast(c.nt) : c.nt.dismiss() }
                    }
                }
                Txt { text: c.nt ? c.nt.summary : ""; font.weight: Font.DemiBold; font.pixelSize: 14; Layout.fillWidth: true; wrapMode: Text.Wrap; elide: Text.ElideNone; maximumLineCount: 2 }
                Txt { visible: text !== ""; text: c.nt ? c.nt.body : ""; variant: true; font.pixelSize: 12; Layout.fillWidth: true; wrapMode: Text.Wrap; elide: Text.ElideRight; maximumLineCount: 4; textFormat: Text.StyledText; font.weight: Font.Normal }
            }
        }
        Flow {
            Layout.fillWidth: true; spacing: 6
            visible: c.nt && c.nt.actions.length > 0
            Repeater {
                model: c.nt ? c.nt.actions : []
                delegate: Chip { required property var modelData; text: modelData.text; onClicked: modelData.invoke() }
            }
        }
        RowLayout {
            Layout.fillWidth: true; spacing: 6
            visible: c.nt && c.nt.hasInlineReply
            Rectangle {
                Layout.fillWidth: true; height: 34; radius: 17; color: Theme.containerHighest
                TextInput { id: reply; anchors.fill: parent; anchors.leftMargin: 14; anchors.rightMargin: 14; verticalAlignment: TextInput.AlignVCenter
                    color: Theme.fg; font.family: Theme.font; font.pixelSize: 13; clip: true; onAccepted: { c.nt.sendInlineReply(text); text = "" }
                    Txt { visible: !parent.text; text: c.nt ? c.nt.inlineReplyPlaceholder : ""; variant: true; anchors.verticalCenter: parent.verticalCenter } }
            }
            Chip { text: "Send"; on: true; onClicked: { c.nt.sendInlineReply(reply.text); reply.text = "" } }
        }
    }
}
