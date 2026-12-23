import QtQuick
import QtQuick.Shapes
import Lithic

// Tsuba's own mark, the one its icon uses at small sizes, in the reader's inks.
Item {
    id: root
    property bool idle: false
    readonly property color bone: idle ? Lithic.fg3 : Lithic.fg
    implicitWidth: 22
    implicitHeight: 22

    // corners of the left half, on a grid of 100; the right one mirrors it
    function line(corners) { return "M" + corners.map(c => c[0] * root.width / 100 + " " + c[1] * root.height / 100).join("L") + "Z"; }
    function mirrored(half) { return half.map(c => [100 - c[0], c[1]]).reverse(); }
    function whole(half) { return root.line(half.concat(root.mirrored(half))); }
    function pair(half) { return root.line(half) + root.line(root.mirrored(half)); }

    component Ink: ShapePath {
        property string d
        strokeColor: "transparent"
        PathSvg { path: d }
    }
    Shape {
        anchors.fill: parent
        preferredRendererType: Shape.CurveRenderer
        Ink { fillColor: root.bone; d: root.whole([[50, 29.4], [42.7, 29.4], [35.5, 14.8], [35.5, 7.6], [28.2, 7.6], [6.4, 0.3], [13.7, 14.8], [28.2, 36.6], [50, 36.6]]) }
        Ink { fillColor: root.bone; d: root.whole([[50, 43.9], [6.4, 43.9], [6.4, 58.4], [13.7, 58.4], [13.7, 73], [20.9, 73], [20.9, 51.2], [50, 51.2]]) }
        Ink { fillColor: root.idle ? Lithic.vein : "#ce5e32"; d: root.whole([[50, 51.2], [28.2, 51.2], [28.2, 80.2], [35.5, 87.5], [50, 94.8]]) }
        Ink { fillColor: Lithic.ground; d: root.pair([[28.2, 58.4], [42.7, 58.4], [42.7, 65.7], [35.5, 65.7]]) }
        Ink { fillColor: Lithic.ground; d: root.whole([[50, 73], [42.7, 73], [42.7, 80.2], [50, 80.2]]) }
        Ink { fillColor: root.bone; d: root.pair([[35.5, 73], [42.7, 73], [42.7, 80.2], [35.5, 80.2]]) }
    }
}
