import QtQuick
import org.kde.plasma.plasma5support as P5S

// Run shell commands via the Plasma executable engine with per-call callbacks.
// run(cmd, cb(code, stdout, stderr)); identical concurrent commands are kept distinct.
P5S.DataSource {
    id: ds
    engine: "executable"
    property var pending: ({})
    property int seq: 0
    onNewData: (src, data) => {
        const cb = pending[src]
        delete pending[src]
        disconnectSource(src)
        if (cb) cb(data["exit code"], data["stdout"] || "", data["stderr"] || "")
    }
    function run(cmd, cb) {
        const c = cmd + " #" + (++seq)
        pending[c] = cb || null
        connectSource(c)
    }
    function q(s) { return "'" + String(s).replace(/'/g, "'\\''") + "'" }
}
