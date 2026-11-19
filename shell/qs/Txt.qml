import QtQuick
Text {
    property bool variant: false
    color: variant ? Theme.fgVariant : Theme.fg
    font.family: Theme.font
    font.pixelSize: 13
    font.weight: Font.Medium
    elide: Text.ElideRight
    renderType: Text.NativeRendering
}
