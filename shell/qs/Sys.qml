pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Small system actions shared by quick settings + bar: brightness, night light, caffeine, theme.
Singleton {
    id: s
    property real brightness: 0.5
    property bool nightLight: false
    property bool caffeine: false
    property int _bmax: 100
    property bool _dragging: false

    function sh(cmd) { Quickshell.execDetached(["sh", "-c", cmd]) }

    function setBrightness(f) {
        brightness = Math.max(0.02, Math.min(1, f))
        bSet.value = Math.round(brightness * _bmax)
        bDebounce.restart()
    }
    QtObject { id: bSet; property int value: 0 }
    Timer { id: bDebounce; interval: 60; onTriggered: s.sh("qdbus6 org.kde.ScreenBrightness /org/kde/ScreenBrightness/display0 org.kde.ScreenBrightness.Display.SetBrightness " + bSet.value + " 0") }

    Process {
        id: bGet
        command: ["sh", "-c", "d=org.kde.ScreenBrightness.Display; p=/org/kde/ScreenBrightness/display0; echo $(qdbus6 org.kde.ScreenBrightness $p $d.Brightness) $(qdbus6 org.kde.ScreenBrightness $p $d.MaxBrightness)"]
        stdout: StdioCollector { onStreamFinished: { const a = text.trim().split(" ").map(Number); if (a.length === 2 && a[1] > 0) { s._bmax = a[1]; if (!bDebounce.running) s.brightness = a[0] / a[1] } } }
    }
    Process {
        id: nlGet
        command: ["kreadconfig6", "--file", "kwinrc", "--group", "NightColor", "--key", "Active", "--default", "false"]
        stdout: StdioCollector { onStreamFinished: s.nightLight = text.trim() === "true" }
    }
    Process {
        id: cafGet
        command: ["clouva-caffeine", "status"]
        stdout: StdioCollector { onStreamFinished: s.caffeine = text.trim() === "on" }
    }
    function refresh() { bGet.running = true; nlGet.running = true; cafGet.running = true }
    Component.onCompleted: refresh()

    function toggleNight() {
        nightLight = !nightLight
        sh("kwriteconfig6 --file kwinrc --group NightColor --key Active " + nightLight + "; qdbus6 org.kde.KWin /KWin reconfigure")
    }
    function toggleCaffeine() { caffeine = !caffeine; sh("clouva-caffeine " + (caffeine ? "on" : "off")) }
    function setDark(dark, ox, oy) {
        const chain = "plasma-apply-lookandfeel -a org.clouva.material." + (dark ? "dark" : "light")
                    + " && kwriteconfig6 --file kdeglobals --group KDE --key AutomaticLookAndFeel true"
        sh("if command -v clouva-themefade >/dev/null; then exec clouva-themefade --mode circle --origin corner --duration 900 -- bash -c '" + chain + "'; else " + chain + "; fi")
    }
    function lock() { sh("loginctl lock-session") }
    function powerMenu() { sh("qdbus6 org.kde.LogoutPrompt /LogoutPrompt org.kde.LogoutPrompt.promptAll") }
    function open(cmd) { sh(cmd) }
}
