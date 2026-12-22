import QtQuick
import shell.services as Ryoku

// Hover and press feedback by colour only: nothing grows or shrinks.
Rectangle {
    id: root
    property bool hovered: false
    property bool pressed: false

    color: Ryoku.Theme.onSurface
    opacity: pressed ? 0.16 : hovered ? 0.08 : 0
    radius: height / 2

    Behavior on opacity {
        NumberAnimation {
            duration: Motion.effectsMs
            easing.type: Easing.BezierSpline
            easing.bezierCurve: Motion.effects
        }
    }
}
