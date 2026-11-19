import QtQuick
import QtQuick.Layouts
import QtQuick.Controls as QQC2
import org.kde.plasma.plasmoid
import org.kde.plasma.core as PlasmaCore
import org.kde.plasma.private.kicker as Kicker
import org.kde.kirigami as Kirigami

// Clouva launcher (phone / desktop style).
// Shelf button = 3x3 dot "apps" pill. Popup = search pill, pinned row, all-apps icon grid, power row.
PlasmoidItem {
    id: root
    M3 { id: m3 }
    Runner { id: sh }

    Plasmoid.backgroundHints: PlasmaCore.Types.DefaultBackground
    toolTipMainText: i18n("Apps")
    toolTipSubText: i18n("All applications")
    preferredRepresentation: compactRepresentation

    property string query: ""
    readonly property bool searching: query.length > 0

    Kicker.RootModel {
        id: rootModel
        autoPopulate: false
        appNameFormat: 0
        flat: true
        sorted: true
        showSeparators: false
        appletInterface: root
        showAllApps: true
        showAllAppsCategorized: false
        showTopLevelItems: true
        showRecentApps: false
        showRecentDocs: false
        showPowerSession: false
        Component.onCompleted: {
            favoritesModel.initForClient("org.clouva.launcher.favorites")
            if (favoritesModel.count < 1) {
                favoritesModel.favorites = [
                    "applications:brave-browser.desktop",
                    "applications:org.kde.dolphin.desktop",
                    "applications:org.kde.konsole.desktop",
                    "applications:code.desktop",
                    "applications:spotify.desktop",
                    "applications:systemsettings.desktop"
                ]
            }
            refresh()
        }
    }
    Kicker.RunnerModel {
        id: runnerModel
        appletInterface: root
        favoritesModel: rootModel.favoritesModel
        mergeResults: true
        runners: ["krunner_services", "calculator", "krunner_systemsettings", "krunner_recentdocuments", "baloosearch"]
    }
    Kicker.ProcessRunner { id: processRunner }

    // all-apps model is the first (only) real row with showTopLevelItems+flat
    readonly property var appsModel: rootModel.count > 0 ? rootModel.modelForRow(0) : null

    onQueryChanged: runnerModel.query = query
    onExpandedChanged: function() { if (!expanded) query = "" }

    // ---------------- shelf button ----------------
    compactRepresentation: MouseArea {
        id: ma
        readonly property real thick: Plasmoid.formFactor === PlasmaCore.Types.Vertical ? width : height
        Layout.minimumWidth: Math.round(thick * 1.0)
        Layout.preferredWidth: Math.round(thick * 1.0)
        Layout.maximumWidth: Math.round(thick * 1.0)
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: root.expanded = !root.expanded

        Rectangle {
            id: pill
            anchors.centerIn: parent
            width: Math.min(parent.width - 2, parent.height - 4, 40)
            height: width
            radius: height / 2
            color: root.expanded ? m3.primaryContainer : m3.containerHigh
            scale: ma.pressed ? 0.92 : 1
            Behavior on scale { NumberAnimation { duration: 160; easing.type: Easing.OutCubic } }
            Behavior on color { ColorAnimation { duration: 150 } }
            Rectangle {
                anchors.fill: parent; radius: parent.radius; color: m3.fgSurface
                opacity: ma.containsMouse ? 0.08 : 0
                Behavior on opacity { NumberAnimation { duration: 150 } }
            }
            Grid {
                anchors.centerIn: parent
                columns: 3; spacing: Math.max(2, Math.round(pill.height * 0.085))
                Repeater {
                    model: 9
                    Rectangle {
                        width: Math.max(3, Math.round(pill.height * 0.115)); height: width; radius: width / 2
                        color: root.expanded ? m3.fgPrimaryContainer : m3.fgSurface
                    }
                }
            }
        }
    }

    // ---------------- popup ----------------
    fullRepresentation: Item {
        id: pop
        Layout.minimumWidth: 560;  Layout.preferredWidth: 560;  Layout.maximumWidth: 560
        Layout.minimumHeight: 680; Layout.preferredHeight: 680; Layout.maximumHeight: 680
        focus: true
        Keys.onEscapePressed: root.expanded = false

        function launch(model, idx) {
            model.trigger(idx, "", null)
            root.expanded = false
        }
        Connections {
            target: root
            function onExpandedChanged() {
                if (root.expanded) {
                    search.forceActiveFocus(); search.text = ""; grid.positionViewAtBeginning()
                    pop.keepGap()
                }
            }
        }
        // Plasma only gaps the popup from the dock while the dock floats. When a window is maximized
        // the dock de-floats and the popup touches it -> force the same gap in every state.
        function keepGap() {
            var w = pop.Window.window
            if (w && w.margin !== undefined) w.margin = Kirigami.Units.largeSpacing
        }
        Component.onCompleted: keepGap()

        ColumnLayout {
            anchors.fill: parent
            anchors.margins: 8
            spacing: 14

            // search pill
            Rectangle {
                Layout.fillWidth: true
                Layout.preferredHeight: 52
                radius: height / 2
                color: search.activeFocus ? m3.containerHighest : m3.containerHigh
                Behavior on color { ColorAnimation { duration: 150 } }
                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: 18; anchors.rightMargin: 10
                    spacing: 12
                    Kirigami.Icon {
                        source: "search"; implicitWidth: 22; implicitHeight: 22
                        color: m3.fgSurfaceVariant; isMask: false
                        opacity: 0.8
                    }
                    QQC2.TextField {
                        id: search
                        Layout.fillWidth: true
                        background: null
                        padding: 0
                        placeholderText: i18n("Search apps, files, settings")
                        placeholderTextColor: m3.fgSurfaceVariant
                        color: m3.fgSurface
                        font.family: m3.font; font.pixelSize: 16
                        verticalAlignment: Text.AlignVCenter
                        selectByMouse: true
                        onTextChanged: root.query = text
                        Keys.onPressed: (e) => {
                            if (e.key === Qt.Key_Down) { (root.searching ? results : grid).forceActiveFocus(); e.accepted = true }
                        }
                        onAccepted: {
                            if (root.searching && results.count > 0) pop.launch(results.model, 0)
                            else if (!root.searching && grid.count > 0) pop.launch(grid.model, 0)
                        }
                    }
                    Rectangle {
                        visible: search.text.length > 0
                        implicitWidth: 32; implicitHeight: 32; radius: 16
                        color: clr.containsMouse ? m3.alpha(m3.fgSurface, 0.10) : "transparent"
                        Text { anchors.centerIn: parent; text: "✕"; color: m3.fgSurfaceVariant; font.pixelSize: 14 }
                        MouseArea { id: clr; anchors.fill: parent; hoverEnabled: true; onClicked: search.text = "" }
                    }
                }
            }

            // ---- idle: pinned + all apps ----
            ColumnLayout {
                visible: !root.searching
                Layout.fillWidth: true
                Layout.fillHeight: true
                spacing: 10

                Text {
                    text: i18n("Pinned")
                    color: m3.fgSurfaceVariant
                    font.family: m3.font; font.pixelSize: 13; font.weight: Font.Medium
                    Layout.leftMargin: 14
                    visible: pinned.count > 0
                }
                // pinned: rounded container with one row
                Rectangle {
                    visible: pinned.count > 0
                    Layout.fillWidth: true
                    Layout.preferredHeight: 104
                    radius: 24
                    color: m3.container
                    ListView {
                        id: pinned
                        anchors.fill: parent
                        anchors.margins: 8
                        orientation: ListView.Horizontal
                        interactive: contentWidth > width
                        clip: true
                        spacing: 0
                        model: rootModel.favoritesModel
                        delegate: AppCell {
                            width: Math.floor(pinned.width / 6); height: pinned.height
                            onActivated: pop.launch(pinned.model, index)
                        }
                    }
                }

                Text {
                    text: i18n("All apps")
                    color: m3.fgSurfaceVariant
                    font.family: m3.font; font.pixelSize: 13; font.weight: Font.Medium
                    Layout.leftMargin: 14
                    Layout.topMargin: 4
                }
                GridView {
                    id: grid
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    clip: true
                    cellWidth: Math.floor(width / 5)
                    cellHeight: 104
                    model: root.appsModel
                    currentIndex: -1
                    boundsBehavior: Flickable.StopAtBounds
                    keyNavigationEnabled: true
                    Keys.onReturnPressed: if (currentIndex >= 0) pop.launch(model, currentIndex)
                    Keys.onEnterPressed: if (currentIndex >= 0) pop.launch(model, currentIndex)
                    QQC2.ScrollBar.vertical: QQC2.ScrollBar { policy: QQC2.ScrollBar.AsNeeded }
                    delegate: AppCell {
                        width: grid.cellWidth; height: grid.cellHeight
                        selected: GridView.isCurrentItem
                        onActivated: pop.launch(grid.model, index)
                    }
                }
            }

            // ---- searching: result list ----
            ListView {
                id: results
                visible: root.searching
                Layout.fillWidth: true
                Layout.fillHeight: true
                clip: true
                spacing: 2
                model: runnerModel.count > 0 ? runnerModel.modelForRow(0) : null
                currentIndex: 0
                boundsBehavior: Flickable.StopAtBounds
                keyNavigationEnabled: true
                Keys.onReturnPressed: pop.launch(model, currentIndex)
                Keys.onEnterPressed: pop.launch(model, currentIndex)
                QQC2.ScrollBar.vertical: QQC2.ScrollBar { policy: QQC2.ScrollBar.AsNeeded }
                delegate: Rectangle {
                    id: row
                    width: results.width; height: 56
                    radius: 16
                    readonly property bool sel: ListView.isCurrentItem || rma.containsMouse
                    color: sel ? m3.alpha(m3.primary, m3.dark ? 0.22 : 0.16) : "transparent"
                    Behavior on color { ColorAnimation { duration: 120 } }
                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: 12; anchors.rightMargin: 12
                        spacing: 14
                        Kirigami.Icon { source: model.decoration; implicitWidth: 36; implicitHeight: 36 }
                        ColumnLayout {
                            Layout.fillWidth: true; spacing: 0
                            Text {
                                Layout.fillWidth: true
                                text: model.display; elide: Text.ElideRight
                                color: m3.fgSurface
                                font.family: m3.font; font.pixelSize: 14; font.weight: Font.Medium
                            }
                            Text {
                                Layout.fillWidth: true
                                visible: text.length > 0
                                text: model.description || ""; elide: Text.ElideRight
                                color: m3.fgSurfaceVariant
                                font.family: m3.font; font.pixelSize: 12
                            }
                        }
                    }
                    MouseArea {
                        id: rma; anchors.fill: parent; hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: pop.launch(results.model, index)
                    }
                }
                Text {
                    anchors.centerIn: parent
                    visible: results.count === 0
                    text: i18n("No results")
                    color: m3.fgSurfaceVariant
                    font.family: m3.font; font.pixelSize: 14
                }
            }

            // ---- footer: user + power ----
            RowLayout {
                Layout.fillWidth: true
                Layout.preferredHeight: 48
                spacing: 10
                Rectangle {
                    Layout.leftMargin: 6
                    implicitWidth: 40; implicitHeight: 40; radius: 20
                    color: m3.primaryContainer
                    Text {
                        anchors.centerIn: parent
                        text: userName.text.length ? userName.text.charAt(0).toUpperCase() : "?"
                        color: m3.fgPrimaryContainer
                        font.family: m3.font; font.pixelSize: 17; font.weight: Font.Bold
                    }
                }
                Text {
                    id: userName
                    Layout.fillWidth: true
                    text: ""
                    color: m3.fgSurface
                    elide: Text.ElideRight
                    font.family: m3.font; font.pixelSize: 14; font.weight: Font.Medium
                    Component.onCompleted: sh.run("getent passwd $USER | cut -d: -f5 | cut -d, -f1", (c, o) => {
                        const n = o.trim(); text = n.length ? n : Qt.application.name
                    })
                }
                Repeater {
                    model: [
                        { tip: i18n("Settings"), ic: "configure",             cmd: "systemsettings" },
                        { tip: i18n("Lock"),     ic: "system-lock-screen",    cmd: "loginctl lock-session" },
                        { tip: i18n("Log out"),  ic: "system-log-out",        cmd: "qdbus6 org.kde.Shutdown /Shutdown org.kde.Shutdown.logout" },
                        { tip: i18n("Restart"),  ic: "system-reboot",         cmd: "systemctl reboot" },
                        { tip: i18n("Shut down"),ic: "system-shutdown",       cmd: "systemctl poweroff" }
                    ]
                    delegate: Item {
                        implicitWidth: 40; implicitHeight: 40
                        Rectangle {
                            id: pb
                            anchors.fill: parent; radius: 20
                            color: m3.containerHigh
                            scale: pma.pressed ? 0.94 : 1
                            Behavior on scale { NumberAnimation { duration: 120; easing.type: Easing.OutCubic } }
                            Rectangle {
                                anchors.fill: parent; radius: parent.radius; color: m3.fgSurface
                                opacity: pma.pressed ? 0.12 : (pma.containsMouse ? 0.08 : 0)
                                Behavior on opacity { NumberAnimation { duration: 120 } }
                            }
                            MaskIcon {
                                anchors.centerIn: parent
                                implicitWidth: 20; implicitHeight: 20
                                source: modelData.ic
                                color: m3.fgSurface
                            }
                        }
                        MouseArea {
                            id: pma; anchors.fill: parent; hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: { root.expanded = false; sh.run(modelData.cmd) }
                        }
                        Tip { shown: pma.containsMouse; text: modelData.tip }
                    }
                }
            }
        }
    }

    // ---------------- app cell (icon over label) ----------------
    component AppCell: Item {
        id: cell
        property bool selected: false
        signal activated()
        readonly property bool hot: cma.containsMouse || selected
        Rectangle {
            anchors.fill: parent; anchors.margins: 2
            radius: 20
            color: m3.fgSurface
            opacity: cma.pressed ? 0.12 : (cell.hot ? 0.08 : 0)
            Behavior on opacity { NumberAnimation { duration: 120 } }
        }
        ColumnLayout {
            anchors.fill: parent
            anchors.margins: 6
            spacing: 6
            Item { Layout.fillHeight: true; Layout.minimumHeight: 0 }
            Kirigami.Icon {
                Layout.alignment: Qt.AlignHCenter
                implicitWidth: 48; implicitHeight: 48
                source: model.decoration
                scale: cma.pressed ? 0.92 : 1
                Behavior on scale { NumberAnimation { duration: 140; easing.type: Easing.OutCubic } }
            }
            Text {
                Layout.fillWidth: true
                horizontalAlignment: Text.AlignHCenter
                text: model.display
                elide: Text.ElideRight
                maximumLineCount: 1
                color: m3.fgSurface
                font.family: m3.font; font.pixelSize: 12
            }
            Item { Layout.fillHeight: true; Layout.minimumHeight: 0 }
        }
        MouseArea {
            id: cma; anchors.fill: parent; hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: cell.activated()
        }
        Tip { shown: cma.containsMouse && model.display.length > 12; text: model.display }
    }
}
