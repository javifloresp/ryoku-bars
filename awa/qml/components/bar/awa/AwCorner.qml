import QtQuick
import QtQuick.Shapes

// Where the island meets the edge of the screen: a square with a quarter circle
// taken out. It is drawn once, at one size, and only scaled when it grows.
Shape {
    id: root
    property real r: 20
    width: r
    height: r
    visible: r > 0
    preferredRendererType: Shape.CurveRenderer
    ShapePath {
        fillColor: AwInk.ground
        strokeColor: "transparent"
        PathSvg { path: "M0 0L" + root.r + " 0A" + root.r + " " + root.r + " 0 0 0 0 " + root.r + "Z" }
    }
}
