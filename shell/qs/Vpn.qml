pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// NetworkManager VPN profiles (vpn / wireguard): list, active state, one-click connect.
Singleton {
    id: v
    property var profiles: []          // [{ name, uuid }]
    property var activeNames: []
    property string busy: ""           // name being connected/disconnected
    readonly property bool connected: activeNames.length > 0
    readonly property bool available: profiles.length > 0
    readonly property string activeName: activeNames.length ? activeNames[0] : ""

    function refresh() { listProc.running = true; actProc.running = true }
    Component.onCompleted: refresh()
    Timer { interval: 5000; running: true; repeat: true; onTriggered: v.refresh() }

    function isActive(name) { return activeNames.indexOf(name) >= 0 }
    function connect(name) { busy = name; runProc.command = ["timeout", "45", "nmcli", "con", "up", "id", name]; runProc.running = true }
    function disconnect(name) { busy = name; runProc.command = ["timeout", "20", "nmcli", "con", "down", "id", name]; runProc.running = true }
    function toggle(name) { if (isActive(name)) disconnect(name); else connect(name) }
    // main tile: drop active VPN, or bring up the only/first profile
    function toggleDefault() {
        if (connected) disconnect(activeName)
        else if (profiles.length) connect(profiles[0].name)
    }

    Process {
        id: listProc
        command: ["nmcli", "-t", "-f", "NAME,TYPE,UUID", "con", "show"]
        stdout: StdioCollector { onStreamFinished: {
            const out = []
            text.split("\n").forEach(l => {
                const p = l.replace(/\\:/g, "\u0001").split(":").map(x => x.replace(/\u0001/g, ":"))
                if (p.length >= 3 && (p[1] === "vpn" || p[1] === "wireguard"))
                    out.push({ name: p[0], uuid: p[2] })
            })
            v.profiles = out
        } }
    }
    Process {
        id: actProc
        command: ["nmcli", "-t", "-f", "NAME,TYPE", "con", "show", "--active"]
        stdout: StdioCollector { onStreamFinished: {
            const out = []
            text.split("\n").forEach(l => {
                const p = l.replace(/\\:/g, "\u0001").split(":").map(x => x.replace(/\u0001/g, ":"))
                if (p.length >= 2 && (p[1] === "vpn" || p[1] === "wireguard")) out.push(p[0])
            })
            v.activeNames = out
        } }
    }
    Process {
        id: runProc
        onRunningChanged: if (!running) { v.busy = ""; v.refresh() }
    }
}
