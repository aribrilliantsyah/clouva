// Shared Material-3-ish tonal palette derived from the active (Material You) color scheme.
// Copied into every Clouva plasmoid by install.sh — edit here: clouva/shell/common/M3.qml
import QtQuick
import org.kde.kirigami as Kirigami

Item {
    id: m3
    // Item (not QtObject) so the Kirigami.Theme attached property resolves & inherits
    // must stay visible (0x0): Kirigami skips theme updates for hidden items
    width: 0; height: 0
    enabled: false
    Kirigami.Theme.colorSet: Kirigami.Theme.Window
    Kirigami.Theme.inherit: false
    readonly property color surface: Kirigami.Theme.backgroundColor
    readonly property color primary: Kirigami.Theme.highlightColor
    readonly property color fgPrimary: Kirigami.Theme.highlightedTextColor
    function lum(c) { return c.r * 0.299 + c.g * 0.587 + c.b * 0.114 }
    readonly property bool dark: lum(surface) < 0.5
    // plasmashell can hand back a stale/dark textColor after a live scheme switch;
    // guard by contrast so text never matches the surface
    readonly property color fgSurface: dark
        ? (lum(Kirigami.Theme.textColor) > 0.55 ? Kirigami.Theme.textColor : mix(Qt.rgba(1,1,1,1), primary, 0.10))
        : (lum(Kirigami.Theme.textColor) < 0.45 ? Kirigami.Theme.textColor : mix(Qt.rgba(0,0,0,1), primary, 0.12))

    function col(c) { return (typeof c === "string") ? Qt.tint(c, "transparent") : c }
    function mix(a, b, t) {
        a = col(a); b = col(b)
        return Qt.rgba(a.r + (b.r - a.r) * t, a.g + (b.g - a.g) * t, a.b + (b.b - a.b) * t, 1)
    }
    function alpha(c, a) { c = col(c); return Qt.rgba(c.r, c.g, c.b, a) }

    // Card / panel container (surface-container): surface tinted toward primary
    readonly property color container: dark ? surface : surface
    // Inactive tiles / chips (surface-container-high)
    readonly property color containerHigh: dark ? Kirigami.Theme.alternateBackgroundColor : Kirigami.Theme.alternateBackgroundColor
    readonly property color containerHighest: dark ? mix(Kirigami.Theme.alternateBackgroundColor, primary, 0.16) : mix(Kirigami.Theme.alternateBackgroundColor, primary, 0.14)
    // Active tile (primary-container) and its content
    readonly property color primaryContainer: dark ? mix(primary, surface, 0.0) : mix(primary, surface, 0.78)
    // derived by contrast: scheme highlightedTextColor is not dark enough on light primary in dark mode
    readonly property color fgPrimaryContainer: dark ? mix(primary, "#000000", 0.78) : mix(primary, "#000000", 0.55)
    readonly property color fgSurfaceVariant: alpha(fgSurface, 0.72)
    readonly property color outline: alpha(fgSurface, 0.12)

    // Radius scale (see clouva/RADIUS.md). Concentric: inner = outer - padding, min radiusInnerMin.
    readonly property real radiusWindow: 16      // KWin/Klassy windows + plasma popups
    readonly property real radiusCard: 24        // desktop widget cards (Apple widget ~22-24)
    readonly property real cardPadding: 16
    readonly property real radiusInnerMin: 6
    function inner(outer, pad) { return Math.max(radiusInnerMin, outer - pad) }
    readonly property real radiusInner: inner(radiusCard, cardPadding)   // 24-16 = 8: surfaces inside a card
    readonly property real radiusTile: 999       // capsule controls
    readonly property string font: "Roboto Flex"
}
