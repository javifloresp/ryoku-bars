import QtQuick
import QtQuick.Shapes
import Lithic
import "Kerf.js" as Kerf

// Two short beams spliced like the bar: a small one on the left, 8 px lower, and
// a long one, with the key that locks them. `joined` brings them together.
Item {
    id: root
    property real joined: 1
    property bool alarm: false
    readonly property real drop: 8
    // where the long beam is clear of the joint
    readonly property real clear: 96
    readonly property bool round: Lithic.style.shape === "round"
    readonly property real mid: Math.round(height / 2)
    // the beams meet first, then the key goes in
    readonly property real met: Math.min(1, joined / 0.75)
    readonly property real driven: Math.max(0, Math.min(1, (joined - 0.75) / 0.25))
    default property alias content: long.data
    property alias block: short.data

    function shortBeam(d) {
        const h = root.height - d, m = root.mid, t = root.drop + d;
        return [[d, t, 7], [82 - d, t], [78 - d, m - 13 - d], [66 - d, m - 13 - d], [62 - d, m + 5 - d], [52 - d, m + 5 - d], [48 - d, h], [d, h, 7]];
    }
    function longBeam(d) {
        const w = root.width - d, h = root.height - root.drop - d, m = root.mid;
        return [[86 + d, d], [w, d, 7], [w, h, 7], [52 + d, h], [56 + d, m + 9 + d], [66 + d, m + 9 + d], [70 + d, m - 9 + d], [82 + d, m - 9 + d]];
    }
    component Beam: Shape {
        id: beam
        property var cornersAt
        anchors.fill: parent
        preferredRendererType: Shape.CurveRenderer
        ShapePath { strokeColor: "transparent"; fillColor: Lithic.ground; PathSvg { path: Kerf.trace(beam.cornersAt(0), root.round, 3) } }
        ShapePath { strokeWidth: 1; strokeColor: root.alarm ? Lithic.mix(Lithic.vein, Lithic.amber, 0.6) : Lithic.mix(Lithic.vein, Lithic.fg3, 0.3); fillColor: "transparent"; PathSvg { path: Kerf.trace(beam.cornersAt(0.5), root.round, 3) } }
    }
    Item {
        id: short
        width: parent.width
        height: parent.height
        x: -26 * (1 - root.met)
        Beam { cornersAt: root.shortBeam }
    }
    Item {
        id: long
        width: parent.width
        height: parent.height
        x: 26 * (1 - root.met)
        Beam { cornersAt: root.longBeam }
    }
    Rectangle {
        x: 64 - width / 2
        y: root.mid - 2 - height / 2 - 14 * (1 - root.driven)
        width: 7
        height: 7
        radius: root.round ? 2 : 0
        rotation: 45
        opacity: root.driven
        color: root.alarm ? Lithic.amber : Lithic.gold
        antialiasing: true
    }
}
