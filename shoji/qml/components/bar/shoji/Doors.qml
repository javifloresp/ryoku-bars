import QtQuick

ShaderEffect {
    property real gap: 0
    property real corner: 20
    property real hub: Math.min(62, height * 0.3)
    readonly property vector2d size: Qt.vector2d(width, height)
    readonly property color glow: SjInk.glow
    readonly property color paper: Qt.darker(SjInk.sel, 1.08)
    readonly property color frame: SjInk.ground
    visible: gap < 1
    fragmentShader: Qt.resolvedUrl("doors.frag.qsb")
}
