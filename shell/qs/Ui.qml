pragma Singleton
import QtQuick
import Quickshell

// Which popup is open + where its anchor sits. Panels read these; the bar writes them.
Singleton {
    id: ui
    property string popup: ""          // "" | clock | quick | notif | sys | weather | traymenu
    property real anchorX: 0           // anchor centre x (screen coords) of the button that opened it
    property var trayItem: null        // SystemTrayItem for traymenu
    property bool settingsOpen: false
    property string requestPage: ""
    property string screenName: ""
    property string lastClosed: ""
    property real closedAt: 0
    function scrOf(item) {
        const w = item.QsWindow.window
        return w && w.screen ? w.screen.name : (Quickshell.screens.length ? Quickshell.screens[0].name : "")
    }
    function toggle(name, item) {
        if (popup === name) { close(); return }
        anchorX = item.mapToItem(null, item.width / 2, 0).x
        screenName = scrOf(item)
        popup = name
    }
    function close() { if (popup !== "") { lastClosed = popup; closedAt = Date.now() } popup = ""; trayItem = null }
    function openAt(name, item) { anchorX = item.mapToItem(null, item.width / 2, 0).x; screenName = scrOf(item); popup = name }
}
