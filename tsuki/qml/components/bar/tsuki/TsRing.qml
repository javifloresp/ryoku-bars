import QtQuick

// The ring of light that measures: the volume, or the time a notice has left.
ShaderEffect {
    property real level: 1
    property real radius: width / 3.1
    property real turn: level * 5
    property color tint: TsInk.sel
    readonly property vector2d size: Qt.vector2d(width, height)
    fragmentShader: Qt.resolvedUrl("ring.frag.qsb")
}
