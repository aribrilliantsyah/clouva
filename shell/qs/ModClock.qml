import QtQuick
import QtQuick.Layouts
import Quickshell
Module {
    id: m
    active: Ui.popup === "clock"
    SystemClock { id: clk; precision: Cfg.get("clockSeconds") ? SystemClock.Seconds : SystemClock.Minutes }
    Txt {
        text: Qt.formatDateTime(clk.date, Cfg.get("clockSeconds") ? Cfg.get("clockFormat").replace("mm", "mm:ss") : Cfg.get("clockFormat"))
        color: m.fg; font.pixelSize: Cfg.get("fontSize"); font.weight: Font.DemiBold
    }
    onClicked: (e) => { if (e.button === Qt.RightButton) Ui.settingsOpen = true; else Ui.toggle("clock", m) }
}
