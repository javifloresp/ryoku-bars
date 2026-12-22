import QtQuick
import QtQuick.Shapes

// The concave fillet where an island or panel meets the top edge, so it hangs
// from the screen instead of floating. `side` is "left" (the fillet sits to the
// left of the shape it belongs to) or "right".
Shape {
    id: root
    property real size: 12
    property color color: "black"
    property string side: "left"

    width: size
    height: size
    preferredRendererType: Shape.CurveRenderer

    ShapePath {
        strokeWidth: 0
        strokeColor: "transparent"
        fillColor: root.color
        // left fillet: filled top-right of the square, carved by an arc centred
        // at its bottom-left; right fillet is the mirror image
        startX: root.side === "left" ? 0 : root.size
        startY: 0
        PathLine { x: root.side === "left" ? root.size : 0; y: 0 }
        PathLine { x: root.side === "left" ? root.size : 0; y: root.size }
        PathArc {
            x: root.side === "left" ? 0 : root.size
            y: 0
            radiusX: root.size
            radiusY: root.size
            direction: root.side === "left" ? PathArc.Counterclockwise : PathArc.Clockwise
        }
    }
}
