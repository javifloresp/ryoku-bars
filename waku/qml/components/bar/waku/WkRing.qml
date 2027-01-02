import QtQuick
import QtQuick.Shapes
import Lithic

// A measure as a ring, with its sign inside.
Item {
    id: root
    property real part: 0
    property string icon: ""
    property bool alarm: false
    property real thick: 5
    // in the bar it jumps to its place, so nothing is drawn between readings
    property bool still: false
    property real shown: Math.max(0, Math.min(1, part || 0))
    Behavior on shown { enabled: !root.still; NumberAnimation { duration: Prefs.ms(400); easing.type: Easing.OutCubic } }
    width: 54
    height: width
    Shape {
        anchors.fill: parent
        preferredRendererType: Shape.CurveRenderer
        ShapePath {
            strokeColor: WkInk.lift; strokeWidth: root.thick; fillColor: "transparent"; capStyle: ShapePath.RoundCap
            PathAngleArc { centerX: root.width / 2; centerY: root.height / 2; radiusX: (root.width - root.thick) / 2; radiusY: radiusX; startAngle: 135; sweepAngle: 270 }
        }
        ShapePath {
            strokeColor: root.alarm ? WkInk.amber : WkInk.sel; strokeWidth: root.thick; fillColor: "transparent"; capStyle: ShapePath.RoundCap
            PathAngleArc { centerX: root.width / 2; centerY: root.height / 2; radiusX: (root.width - root.thick) / 2; radiusY: radiusX; startAngle: 135; sweepAngle: Math.max(0.1, 270 * root.shown) }
        }
    }
    Glyph { visible: root.icon !== ""; anchors.centerIn: parent; name: root.icon; size: Math.round(root.width * 0.36); ink: root.alarm ? WkInk.amber : WkInk.fg2 }
}
