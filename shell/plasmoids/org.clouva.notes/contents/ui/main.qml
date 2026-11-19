import QtQuick
import QtQuick.Layouts
import QtQuick.Controls as QQC2
import org.kde.plasma.plasmoid
import org.kde.plasma.core as PlasmaCore
import org.kde.plasma.plasma5support as P5S
import org.kde.kirigami as Kirigami

// Clouva Quick Notes — sticky-note card. Notes = markdown files in ~/Documents/Clouva Notes.
// AI: Tidy (Rambler-style clean-up), Summarize, Ask — via ~/.local/bin/clouva-ai.
PlasmoidItem {
    id: root
    M3 { id: m3 }

    preferredRepresentation: fullRepresentation
    Plasmoid.backgroundHints: PlasmaCore.Types.NoBackground
    switchWidth: Kirigami.Units.gridUnit * 10
    switchHeight: Kirigami.Units.gridUnit * 10

    // ---------------------------------------------------------------- state
    property var notes: []
    property string currentId: ""
    property string loadedText: ""
    property bool dirty: false
    property string aiBusy: ""          // "", "tidy", "summarize", "ask"
    property string aiResult: ""
    property string aiError: ""
    property string aiMode: ""
    property string status: ""

    // ---------------------------------------------------------------- process runner
    property var pending: ({})
    P5S.DataSource {
        id: exec
        engine: "executable"
        onNewData: (src, data) => {
            const cb = root.pending[src]
            delete root.pending[src]
            disconnectSource(src)
            if (cb) cb(data["exit code"], data["stdout"] || "", data["stderr"] || "")
        }
    }
    property int seq: 0
    function run(cmd, cb) {
        // unique suffix so identical commands are not deduplicated by the engine
        const c = cmd + " #" + (++seq)
        pending[c] = cb
        exec.connectSource(c)
    }
    function q(s) { return "'" + String(s).replace(/'/g, "'\\''") + "'" }
    function b64(s) { return Qt.btoa(unescape(encodeURIComponent(s))) }

    function refresh(selectId) {
        run("clouva-notes list", (code, out) => {
            try {
                const r = JSON.parse(out)
                if (!r.ok) return
                notes = r.notes
                if (selectId) open_(selectId)
                else if (!currentId && notes.length) open_(notes[0].id)
                else if (!notes.length) { currentId = ""; editor.text = ""; loadedText = "" }
            } catch (e) { status = "list failed" }
        })
    }
    function open_(id) {
        saveNow()
        run("clouva-notes read " + q(id), (code, out) => {
            try {
                const r = JSON.parse(out)
                if (!r.ok) return
                currentId = r.id
                loadedText = r.content
                editor.text = r.content
                dirty = false
                aiResult = ""; aiError = ""
            } catch (e) {}
        })
    }
    function saveNow() {
        if (!dirty) return
        const txt = editor.text
        const id = currentId || "new"
        dirty = false
        if (!currentId && !txt.trim()) return
        run("clouva-notes write " + q(id) + " " + q(b64(txt)), (code, out) => {
            try {
                const r = JSON.parse(out)
                if (r.ok) {
                    const wasNew = !currentId
                    currentId = r.id; loadedText = txt
                    status = i18n("Saved")
                    statusTimer.restart()
                    if (wasNew) refresh(); else refreshListOnly()
                }
            } catch (e) { status = i18n("Save failed") }
        })
    }
    function refreshListOnly() {
        run("clouva-notes list", (c, out) => { try { const r = JSON.parse(out); if (r.ok) notes = r.notes } catch (e) {} })
    }
    function newNote() {
        saveNow()
        currentId = ""; loadedText = ""; editor.text = ""; dirty = false
        aiResult = ""; aiError = ""
        editor.forceActiveFocus()
    }
    function deleteNote() {
        if (!currentId) { editor.text = ""; return }
        const id = currentId
        currentId = ""; dirty = false
        run("clouva-notes delete " + q(id), () => refresh())
    }
    function ai(mode, question) {
        saveNow()
        const txt = editor.text
        if (!txt.trim() && mode !== "ask") { aiError = i18n("Write something first"); aiMode = mode; return }
        aiBusy = mode; aiMode = mode; aiResult = ""; aiError = ""
        let cmd = "clouva-ai " + mode + " --text " + q(txt)
        if (mode === "ask") cmd += " --question " + q(question)
        run(cmd, (code, out, err) => {
            aiBusy = ""
            if (code === 0) aiResult = out.trim()
            else aiError = (err.trim().split("\n").pop() || i18n("AI failed"))
        })
    }
    function applyResult() {
        if (!aiResult) return
        if (aiMode === "tidy") editor.text = aiResult
        else editor.text = editor.text.replace(/\s+$/, "") + "\n\n## " + (aiMode === "summarize" ? i18n("Summary") : i18n("Answer")) + "\n" + aiResult + "\n"
        dirty = true; saveNow()
        aiResult = ""
    }

    Timer { id: autosave; interval: 1200; onTriggered: root.saveNow() }
    Timer { id: statusTimer; interval: 1600; onTriggered: root.status = "" }
    Timer { interval: 30000; running: true; repeat: true; onTriggered: if (!root.dirty) root.refreshListOnly() }
    Component.onCompleted: refresh()
    Component.onDestruction: saveNow()

    // ---------------------------------------------------------------- UI
    fullRepresentation: Item {
        Layout.minimumWidth: 260
        Layout.minimumHeight: 280
        Layout.preferredWidth: 320
        Layout.preferredHeight: 380

        component Chip: Rectangle {
            id: chip
            property string text
            property string icon
            property bool primary: false
            property bool busy: false
            signal clicked()
            implicitHeight: 32
            implicitWidth: row.implicitWidth + (icon.length > 0 ? 28 : 32)
            radius: height / 2
            color: primary ? m3.primaryContainer : m3.containerHigh
            readonly property color fg: primary ? m3.fgPrimaryContainer : m3.fgSurface
            scale: cma.pressed ? 0.96 : 1
            Behavior on scale { NumberAnimation { duration: 160; easing.type: Easing.OutCubic } }
            Behavior on color { ColorAnimation { duration: 220; easing.type: Easing.OutCubic } }
            Rectangle { anchors.fill: parent; radius: parent.radius; color: chip.fg
                        opacity: cma.pressed ? 0.12 : cma.containsMouse ? 0.08 : 0
                        Behavior on opacity { NumberAnimation { duration: 180 } } }
            RowLayout {
                id: row
                anchors.centerIn: parent
                spacing: 6
                MaskIcon {
                    Layout.alignment: Qt.AlignVCenter
                    implicitWidth: 16; implicitHeight: 16
                    source: chip.icon; isMask: true; color: chip.fg
                    visible: chip.icon.length > 0
                    RotationAnimator on rotation { running: chip.busy; from: 0; to: 360; duration: 1100; loops: Animation.Infinite }
                    rotation: 0
                }
                Text { Layout.alignment: Qt.AlignVCenter; verticalAlignment: Text.AlignVCenter; text: chip.text; color: chip.fg
                       font.family: m3.font; font.pixelSize: 12; font.weight: Font.Medium }
            }
            MouseArea { id: cma; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                        enabled: !root.aiBusy || !chip.busy; onClicked: chip.clicked() }
        }
        component IconBtn: Rectangle {
            id: ib
            property string icon
            property string tip
            signal clicked()
            implicitWidth: 32; implicitHeight: 32; radius: 16
            color: "transparent"
            Rectangle { anchors.fill: parent; radius: 16; color: m3.fgSurface
                        opacity: ibma.pressed ? 0.14 : ibma.containsMouse ? 0.08 : 0
                        Behavior on opacity { NumberAnimation { duration: 180 } } }
            scale: ibma.pressed ? 0.94 : 1
            Behavior on scale { NumberAnimation { duration: 160; easing.type: Easing.OutCubic } }
            MaskIcon { anchors.centerIn: parent; width: 18; height: 18; source: ib.icon; isMask: true; color: m3.fgSurface }
            MouseArea { id: ibma; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: ib.clicked() }
            Tip { shown: ibma.containsMouse; text: tip }
        }

        Card {
            id: card
            
            anchors.fill: parent
            anchors.margins: 6
            padding: 14

            ColumnLayout {
                anchors.fill: parent
                spacing: 8

                // header
                RowLayout {
                    Layout.fillWidth: true
                    spacing: 2
                    Text {
                        text: i18n("Quick Notes")
                        color: m3.fgSurface
                        font.family: m3.font; font.pixelSize: 15; font.weight: Font.DemiBold
                        Layout.leftMargin: 4
                    }
                    Text {
                        text: root.status
                        color: m3.fgSurfaceVariant
                        font.family: m3.font; font.pixelSize: 11
                        opacity: root.status ? 1 : 0
                        Behavior on opacity { NumberAnimation { duration: 250 } }
                        Layout.leftMargin: 6
                    }
                    Item { Layout.fillWidth: true }
                    IconBtn { icon: "list-add-symbolic"; tip: i18n("New note"); onClicked: root.newNote() }
                    IconBtn { icon: "edit-delete-symbolic"; tip: i18n("Delete note"); onClicked: root.deleteNote() }
                    IconBtn { icon: "folder-open-symbolic"; tip: i18n("Open notes folder")
                              onClicked: root.run("mkdir -p \"$HOME/Documents/Clouva Notes\" && xdg-open \"$HOME/Documents/Clouva Notes\"", () => {}) }
                }

                // note tabs (most recent first)
                ListView {
                    id: tabs
                    Layout.fillWidth: true
                    Layout.preferredHeight: 32
                    orientation: ListView.Horizontal
                    spacing: 6
                    clip: true
                    visible: root.notes.length > 0
                    model: root.notes
                    boundsBehavior: Flickable.StopAtBounds
                    delegate: Rectangle {
                        required property var modelData
                        readonly property bool cur: modelData.id === root.currentId
                        height: 32
                        width: Math.min(140, tl.implicitWidth + 28)
                        radius: 16
                        color: cur ? m3.primaryContainer : "transparent"
                        border.width: cur ? 0 : 1
                        border.color: m3.outline
                        Behavior on color { ColorAnimation { duration: 220; easing.type: Easing.OutCubic } }
                        Text {
                            id: tl
                            anchors.centerIn: parent
                            width: Math.min(implicitWidth, 112)
                            verticalAlignment: Text.AlignVCenter
                            text: modelData.title
                            elide: Text.ElideRight
                            color: cur ? m3.fgPrimaryContainer : m3.fgSurfaceVariant
                            font.family: m3.font; font.pixelSize: 12; font.weight: cur ? Font.DemiBold : Font.Normal
                        }
                        MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: root.open_(modelData.id) }
                    }
                }

                // editor — sticky-note surface
                Rectangle {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    radius: m3.radiusInner
                    color: m3.containerHigh
                    QQC2.ScrollView {
                        anchors.fill: parent
                        anchors.margins: 4
                        QQC2.TextArea {
                            id: editor
                            wrapMode: TextEdit.Wrap
                            placeholderText: i18n("Jot something down… then let AI tidy it up")
                            color: m3.fgSurface
                            placeholderTextColor: m3.fgSurfaceVariant
                            font.family: m3.font; font.pixelSize: 13
                            selectByMouse: true
                            background: Item {}
                            leftPadding: 10; rightPadding: 10; topPadding: 8; bottomPadding: 8
                            onTextChanged: if (text !== root.loadedText) { root.dirty = true; autosave.restart() }
                            Keys.onPressed: (e) => {
                                if ((e.modifiers & Qt.ControlModifier) && e.key === Qt.Key_S) { root.saveNow(); e.accepted = true }
                            }
                        }
                    }
                }

                // AI result sheet
                Rectangle {
                    id: sheet
                    Layout.fillWidth: true
                    readonly property bool shown: root.aiBusy !== "" || root.aiResult !== "" || root.aiError !== ""
                    Layout.preferredHeight: shown ? Math.min(170, resCol.implicitHeight + 20) : 0
                    Behavior on Layout.preferredHeight { NumberAnimation { duration: 280; easing.type: Easing.OutCubic } }
                    opacity: shown ? 1 : 0
                    Behavior on opacity { NumberAnimation { duration: 220 } }
                    visible: Layout.preferredHeight > 1
                    radius: 18
                    color: m3.primaryContainer
                    clip: true
                    ColumnLayout {
                        id: resCol
                        anchors.fill: parent; anchors.margins: 10
                        spacing: 6
                        Text {
                            visible: root.aiBusy !== ""
                            text: root.aiBusy === "tidy" ? i18n("Tidying…") : root.aiBusy === "summarize" ? i18n("Summarizing…") : i18n("Thinking…")
                            color: m3.fgPrimaryContainer
                            font.family: m3.font; font.pixelSize: 12
                            SequentialAnimation on opacity {
                                running: root.aiBusy !== ""; loops: Animation.Infinite
                                NumberAnimation { to: 0.4; duration: 650; easing.type: Easing.InOutSine }
                                NumberAnimation { to: 1; duration: 650; easing.type: Easing.InOutSine }
                            }
                        }
                        QQC2.ScrollView {
                            visible: root.aiResult !== "" || root.aiError !== ""
                            Layout.fillWidth: true
                            Layout.fillHeight: true
                            Layout.preferredHeight: resText.implicitHeight
                            Text {
                                id: resText
                                width: resCol.width - 4
                                wrapMode: Text.Wrap
                                textFormat: root.aiError ? Text.PlainText : Text.MarkdownText
                                text: root.aiError ? "⚠ " + root.aiError : root.aiResult
                                color: m3.fgPrimaryContainer
                                font.family: m3.font; font.pixelSize: 12
                            }
                        }
                        RowLayout {
                            visible: root.aiResult !== "" || root.aiError !== ""
                            Layout.fillWidth: true
                            Item { Layout.fillWidth: true }
                            Chip { text: i18n("Dismiss"); onClicked: { root.aiResult = ""; root.aiError = "" } }
                            Chip { visible: root.aiResult !== ""; primary: false
                                   text: root.aiMode === "tidy" ? i18n("Replace note") : i18n("Add to note")
                                   onClicked: root.applyResult() }
                        }
                    }
                }

                // ask field
                Rectangle {
                    id: askBox
                    property bool open: false
                    Layout.fillWidth: true
                    Layout.preferredHeight: open ? 36 : 0
                    Behavior on Layout.preferredHeight { NumberAnimation { duration: 240; easing.type: Easing.OutCubic } }
                    visible: Layout.preferredHeight > 1
                    clip: true
                    radius: 18
                    color: m3.containerHigh
                    QQC2.TextField {
                        id: askField
                        anchors.fill: parent; anchors.leftMargin: 10; anchors.rightMargin: 10
                        placeholderText: i18n("Ask about this note…")
                        color: m3.fgSurface
                        placeholderTextColor: m3.fgSurfaceVariant
                        font.family: m3.font; font.pixelSize: 12
                        background: Item {}
                        onAccepted: { if (text.trim()) { root.ai("ask", text); text = ""; askBox.open = false } }
                        Keys.onEscapePressed: askBox.open = false
                    }
                }

                // AI actions
                RowLayout {
                    Layout.fillWidth: true
                    spacing: 6
                    Chip { text: i18n("Tidy"); icon: root.aiBusy === "tidy" ? "view-refresh-symbolic" : "tools-wizard-symbolic"
                           primary: true; busy: root.aiBusy === "tidy"; onClicked: root.ai("tidy") }
                    Chip { text: i18n("Summarize"); icon: root.aiBusy === "summarize" ? "view-refresh-symbolic" : "view-list-text-symbolic"
                           busy: root.aiBusy === "summarize"; onClicked: root.ai("summarize") }
                    Chip { text: i18n("Ask"); icon: root.aiBusy === "ask" ? "view-refresh-symbolic" : "help-about-symbolic"
                           busy: root.aiBusy === "ask"
                           onClicked: { askBox.open = !askBox.open; if (askBox.open) askField.forceActiveFocus() } }
                    Item { Layout.fillWidth: true }
                }
            }
        }
    }
}
