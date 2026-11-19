//@ pragma UseQApplication
import QtQuick
import Quickshell
import Quickshell.Io

ShellRoot {
    Variants {
        model: Quickshell.screens
        Bar {}
    }
    Variants { model: Quickshell.screens; Toasts {} }
    Settings {}

    // qs -c clouva ipc call ui toggle quick   (keybinds / testing)
    IpcHandler {
        target: "ui"
        function toggle(name: string): void {
            if (Ui.popup === name) { Ui.close(); return }
            const s = Quickshell.screens[0]
            Ui.anchorX = name === "clock" ? 120 : s.width - 80
            Ui.screenName = s.name
            Ui.popup = name
        }
        function close(): void { Ui.close() }
        function settings(): void { Ui.settingsOpen = !Ui.settingsOpen }
        function page(p: string): void { Ui.requestPage = p }
    }
}
