import QtQuick
import QtQuick.Shapes
import Lithic

// A small ring that fills up, with its sign inside.
Item {
    id: root
    property real part: 0
    property bool alarm: false
    property string icon: ""
    width: 22
    height: 22
    component Arc: ShapePath {
        property real sweep: 360
        fillColor: "transparent"
        strokeWidth: 2.4
        capStyle: ShapePath.RoundCap
        PathAngleArc { centerX: 11; centerY: 11; radiusX: 9.5; radiusY: 9.5; startAngle: -90; sweepAngle: sweep }
    }
    Shape {
        anchors.fill: parent
        preferredRendererType: Shape.CurveRenderer
        Arc { strokeColor: TsInk.lift }
        Arc { strokeColor: root.alarm ? TsInk.amber : TsInk.sel; sweep: 360 * Math.max(0.01, Math.min(1, root.part || 0)) }
    }
    Glyph { anchors.centerIn: parent; name: root.icon; size: 11; ink: root.alarm ? TsInk.amber : TsInk.fg2 }
}
