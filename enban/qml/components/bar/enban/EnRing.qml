import QtQuick
import QtQuick.Shapes

// A small measure as a ring open at its foot.
Shape {
    id: root
    property real part: 0
    property real thick: 2.5
    property color ink: EnInk.sel
    preferredRendererType: Shape.CurveRenderer
    component Arc: ShapePath {
        property real sweep: 270
        strokeWidth: root.thick
        fillColor: "transparent"
        capStyle: ShapePath.RoundCap
        PathAngleArc { centerX: root.width / 2; centerY: root.height / 2; radiusX: (root.width - root.thick) / 2; radiusY: radiusX; startAngle: 135; sweepAngle: sweep }
    }
    Arc { strokeColor: EnInk.lift }
    Arc { strokeColor: root.ink; sweep: Math.max(0.1, 270 * Math.max(0, Math.min(1, root.part || 0))) }
}
