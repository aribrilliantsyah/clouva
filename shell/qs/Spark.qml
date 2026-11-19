import QtQuick
// Tiny area chart. `values`: array; `max`: fixed max or 0 for auto.
Canvas {
    id: c
    property var values: []
    property real max: 0
    property color color: Theme.primary
    onValuesChanged: requestPaint()
    onColorChanged: requestPaint()
    onPaint: {
        const g = getContext("2d"); g.reset()
        const v = values; if (!v || v.length < 2) return
        let mx = max > 0 ? max : Math.max.apply(null, v.concat([1]))
        const n = 60, dx = width / (n - 1), off = n - v.length
        g.beginPath(); g.moveTo(off * dx, height)
        for (let i = 0; i < v.length; i++) g.lineTo((off + i) * dx, height - Math.min(1, v[i] / mx) * (height - 2) - 1)
        g.lineTo(width, height); g.closePath()
        g.fillStyle = Qt.rgba(color.r, color.g, color.b, 0.28); g.fill()
        g.beginPath()
        for (let i = 0; i < v.length; i++) { const x = (off + i) * dx, y = height - Math.min(1, v[i] / mx) * (height - 2) - 1; i ? g.lineTo(x, y) : g.moveTo(x, y) }
        g.strokeStyle = color; g.lineWidth = 1.6; g.stroke()
    }
}
