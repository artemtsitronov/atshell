import QtQuick

// One direction of the frost's gaussian blur, see shaders/frost.frag.
ShaderEffect {
    required property var glass
    property var source
    property vector2d direction
    readonly property vector2d size: Qt.vector2d(width, height)
    readonly property real strength: glass.strength * glass.amount
    readonly property real solid: glass.solid
    readonly property real tint: glass.tint * glass.amount
    readonly property color tintColor: Theme.colors.bg

    anchors.fill: parent
    fragmentShader: Qt.resolvedUrl("shaders/frost.frag.qsb")
    layer.enabled: true         // only drawn again when something below changes
    layer.mipmap: true
}
