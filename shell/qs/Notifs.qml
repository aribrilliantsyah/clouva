pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Services.Notifications

// Notification daemon (replaces Plasma's). `history` = everything not dismissed, `toasts` = currently popping up.
Singleton {
    id: n
    property bool dnd: false
    property bool ok: srv.ok
    readonly property var history: srv.trackedNotifications.values
    readonly property int count: history.length
    property var toasts: []             // Notification objects currently visible as toast

    function dismissAll() { const a = history.slice(); for (const x of a) x.dismiss() }
    signal toastHide(var nt)            // ask the toast view to animate out
    function hideToast(nt) { toastHide(nt); hideTimer.pending.push(nt); hideTimer.restart() }
    // X on a toast: slide it out first, only then really dismiss (dismiss() fires `closed`, which would pop it away instantly)
    property var dismissQ: []
    function dismissToast(nt) { if (dismissQ.indexOf(nt) < 0) dismissQ.push(nt); hideToast(nt) }
    function removeToast(nt) {
        toasts = toasts.filter(t => t !== nt)
        const i = dismissQ.indexOf(nt)
        if (i >= 0) { dismissQ.splice(i, 1); nt.dismiss() }
    }
    // safety net: if no view animated it out (e.g. no window), drop it anyway
    Timer { id: hideTimer; property var pending: []; interval: 900
        onTriggered: { for (const t of pending) n.removeToast(t); pending = [] } }

    NotificationServer {
        id: srv
        property bool ok: true
        keepOnReload: true
        actionsSupported: true
        bodySupported: true
        bodyMarkupSupported: true
        bodyHyperlinksSupported: false
        bodyImagesSupported: false
        imageSupported: true
        persistenceSupported: true
        inlineReplySupported: true
        actionIconsSupported: false
        onNotification: (nt) => {
            nt.tracked = true
            if (n.dnd && nt.urgency !== NotificationUrgency.Critical) return
            n.toasts = [nt].concat(n.toasts.filter(t => t !== nt)).slice(0, 4)
            nt.closed.connect(() => n.removeToast(nt))
        }
    }
}
