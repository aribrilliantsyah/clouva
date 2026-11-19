import QtQuick
import QtQuick.Layouts
Module {
    id: m
    active: Ui.popup === "weather"
    want: Weather.ok
    Icon { name: Weather.ok ? Weather.data.icon + "-symbolic" : "weather-none-available-symbolic"; size: Cfg.get("iconSize"); color: m.fg }
    Txt { text: Weather.ok ? Weather.unit(Weather.data.temp) : "--"; color: m.fg; font.pixelSize: Cfg.get("fontSize") }
    onClicked: Ui.toggle("weather", m)
}
