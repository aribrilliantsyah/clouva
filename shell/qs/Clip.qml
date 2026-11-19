pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Clipboard history backed by cliphist (filled by clouva-clip-{text,image}.service).
Singleton {
    id: c
    property var items: []          // [{ id, text, image }]
    readonly property int count: items.length

    function sh(cmd) { Quickshell.execDetached(["sh", "-c", cmd]) }
    function refresh() { lister.running = true }

    Process {
        id: lister
        command: ["cliphist", "list"]
        stdout: StdioCollector {
            onStreamFinished: {
                const out = []
                for (const ln of text.split("\n")) {
                    const t = ln.indexOf("\t")
                    if (t < 0) continue
                    const id = ln.slice(0, t), body = ln.slice(t + 1)
                    const img = /^\[\[ binary data .*\]\]$/.test(body)
                    out.push({ id: id, image: img, text: img ? body.replace(/^\[\[ binary data /, "").replace(/ \]\]$/, "") : body })
                    if (out.length >= 60) break
                }
                c.items = out
            }
        }
    }
    function paste(it) { sh("cliphist decode " + it.id + " | wl-copy") }
    function remove(it) { sh("printf '%s\\t\\n' " + it.id + " | cliphist delete"); items = items.filter(x => x.id !== it.id) }
    function wipe() { sh("cliphist wipe"); items = [] }
    Component.onCompleted: refresh()
}
