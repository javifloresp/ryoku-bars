import QtQuick
import QtQuick.Shapes

// What rounds an inner corner of the frame: a square with a quarter circle
// taken out. As drawn it is the top left one; turn it for the others.
Shape {
    id: root
    readonly property real r: Prefs.s.corner
    width: r
    height: r
    visible: r > 0
    preferredRendererType: Shape.CurveRenderer
    ShapePath {
        fillColor: WkInk.ground
        strokeColor: "transparent"
        PathSvg { path: "M0 0L" + root.r + " 0A" + root.r + " " + root.r + " 0 0 0 0 " + root.r + "Z" }
    }
}
