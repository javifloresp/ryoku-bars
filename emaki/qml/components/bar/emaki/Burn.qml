import QtQuick
import Lithic

// A loose sheet with the fire on it. It redraws only while `moving`.
ShaderEffect {
    id: root
    property real t: 0
    property real front: 0
    property real radial: 0
    property real hot: 0
    property real seed: Math.random() * 500
    property rect sheet
    property bool moving: false
    // no flames: the paper only draws back
    readonly property bool calm: !Prefs.s.noticeFire || Lithic.reduceMotion
    readonly property real glow: calm ? 0 : 1
    readonly property vector2d size: Qt.vector2d(width, height)
    readonly property vector4d box: Qt.vector4d(sheet.x + sheet.width / 2, sheet.y + sheet.height / 2, sheet.width / 2, sheet.height / 2)
    readonly property color paper: EmInk.paper
    fragmentShader: Qt.resolvedUrl("burn.frag.qsb")
    Behavior on hot { NumberAnimation { duration: 220 } }
    Timer { interval: 33; repeat: true; running: root.moving && !root.calm; onTriggered: root.t += 0.033 }
}
