import QtQuick
import QtQuick.Layouts
// File-transfer chip: icon + speed (or %), only while something is copying unless "Always show" is on.
Module {
    id: m
    active: Ui.popup === "jobs"
    want: Jobs.count > 0 || Cfg.get("jobsAlways") || m.active
    Icon { size: Cfg.get("iconSize"); color: m.fg; src: Qt.resolvedUrl("glyphs/transfer.svg"); opacity: Jobs.count > 0 ? 1 : 0.55 }
    Txt {
        visible: Jobs.count > 0
        color: m.fg; font.pixelSize: Cfg.get("fontSize"); font.features: { "tnum": 1 }
        text: (Jobs.count > 1 ? Jobs.count + " jobs  ·  " : "") + (Jobs.percent >= 0 ? Math.round(Jobs.percent) + "%  " : "") + (Jobs.speed > 0 ? Jobs.rate(Jobs.speed) : "…")
    }
    onClicked: Ui.toggle("jobs", m)
}
