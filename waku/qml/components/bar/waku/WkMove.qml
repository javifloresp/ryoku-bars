import QtQuick

// The movement of what goes from one place to another.
NumberAnimation {
    duration: Prefs.ms(360)
    easing.type: Easing.BezierSpline
    easing.bezierCurve: Prefs.arrive
}
