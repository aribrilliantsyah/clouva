
    // Clouva: Plasma task-manager thumbnail tooltip -> rounded, bordered, no shadow
    readonly property bool __tip: radius === 8 && verticalOffset === 3 && horizontalOffset === 0 && Qt.colorEqual(color, "black") && source !== null && source !== undefined
    Component.onCompleted: { if (__tip) dbs.visible = false }
    Loader {
        anchors.fill: parent
        active: root.__tip
        sourceComponent: Item {
            id: wrap
            readonly property size ss: (root.source && root.source.streamSize && root.source.streamSize.width > 0) ? root.source.streamSize : Qt.size(width, height)
            readonly property real k: Math.min(width / ss.width, height / ss.height)
            readonly property real cw: Math.max(1, Math.round(ss.width * k))
            readonly property real ch: Math.max(1, Math.round(ss.height * k))
            Item {
                id: fit
                width: wrap.cw; height: wrap.ch
                anchors.centerIn: parent
                ShaderEffectSource {
                    id: snap
                    anchors.fill: parent
                    sourceItem: root.source
                    sourceRect: Qt.rect((wrap.width - wrap.cw) / 2, (wrap.height - wrap.ch) / 2, wrap.cw, wrap.ch)
                    hideSource: true
                    live: true
                    visible: false
                }
                Rectangle { id: msk; anchors.fill: parent; radius: 5; visible: false; layer.enabled: true }
                MultiEffect {
                    anchors.fill: parent
                    source: snap
                    maskEnabled: true
                    maskSource: msk
                }
                Rectangle {
                    anchors.fill: parent
                    radius: 5
                    color: "transparent"
                    border.width: 1
                    border.color: Qt.rgba(0, 0, 0, 0.16)
                }
            }
        }
    }
}
