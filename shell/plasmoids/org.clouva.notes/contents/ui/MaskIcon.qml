import QtQuick
import QtQuick.Effects
import org.kde.kirigami as Kirigami

// Symbolic icon forced to one flat color. Kirigami isMask fails on icon themes that
// hardcode fills (e.g. Papirus-Dark), so whiten + colorize with MultiEffect instead.
Kirigami.Icon {
    id: icon
    layer.enabled: true
    layer.effect: MultiEffect {
        brightness: 1.0
        colorization: 1.0
        colorizationColor: icon.color
    }
}
