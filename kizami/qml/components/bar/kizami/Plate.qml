import QtQuick
import QtQuick.Shapes
import Lithic
import "Kerf.js" as Kerf

// The bar's body: a raised middle spliced to a lower beam on each side, by a
// stepped joint with a key in it. `drawn` rules the outlines, `joined` brings them together.
Item {
    id: root
    // where the middle's lower edge ends on the right; the joint climbs 49 px from
    // there, and the left one mirrors it
    property real joint: 0
    property real strip: 46
    property real lift: 10
    property real cut: 8
    property real drawn: 1
    property real joined: 1
    readonly property bool round: Lithic.style.shape === "round"

    // clockwise, inset by `d`
    function mirrored(corners) { return corners.map(c => [root.width - c[0], c[1], c[2]]).reverse(); }
    function middle(d) {
        const j = root.joint - d, h = root.strip - d;
        const half = [[j + 48, d], [j + 40, 19 - d], [j + 22, 19 - d], [j + 14, 38 - d], [j + 4, 38 - d], [j, h]];
        return half.concat(root.mirrored(half));
    }
    function leftBeam(d) { return root.mirrored(root.rightBeam(d)); }
    function rightBeam(d) {
        const j = root.joint + d, w = root.width - d, t = root.lift + d, h = root.lift + root.strip - d;
        return [[j + 49, t], [w, t, root.cut], [w, h, root.cut], [j + 1, h], [j + 7, 42 + d], [j + 17, 42 + d], [j + 25, 23 + d], [j + 43.5, 23 + d]];
    }

    component Beam: Shape {
        id: beam
        property var cornersAt
        property real span: 0
        // a little more than the outline's length
        readonly property real lap: 2 * (span + root.strip) + 80
        width: root.width
        height: root.height
        preferredRendererType: Shape.CurveRenderer
        ShapePath {
            strokeColor: "transparent"
            fillColor: Lithic.alpha(Prefs.paper, Prefs.paper.a * root.drawn)
            PathSvg { path: Kerf.trace(beam.cornersAt(0), root.round, 3) }
        }
        ShapePath {
            strokeWidth: 1
            strokeStyle: root.drawn < 1 ? ShapePath.DashLine : ShapePath.SolidLine
            dashPattern: [Math.max(0.01, root.drawn * beam.lap), beam.lap]
            strokeColor: Lithic.mix(Lithic.vein, Lithic.fg3, 0.3)
            fillColor: "transparent"
            PathSvg { path: Kerf.trace(beam.cornersAt(0.5), root.round, 3) }
        }
    }
    Beam { cornersAt: root.leftBeam; span: root.width - root.joint; x: -48 * (1 - root.joined) }
    Beam { cornersAt: root.middle; span: 2 * root.joint - root.width + 96; y: -24 * (1 - root.joined) }
    Beam { cornersAt: root.rightBeam; span: root.width - root.joint; x: 48 * (1 - root.joined) }

    // the keys that lock the joints, driven in once the beams have met
    Repeater {
        model: [root.width - root.joint - 22, root.joint + 22]
        Rectangle {
            required property real modelData
            readonly property real driven: Math.max(0, Math.min(1, (root.joined - 0.9) * 10))
            x: modelData - width / 2
            y: 30.5 - height / 2 - 8 * (1 - driven)
            width: 7
            height: 7
            radius: root.round ? 2 : 0
            rotation: 45
            opacity: driven
            color: Lithic.gold
            antialiasing: true
        }
    }

    // the screen tone fading in from each end, and the registration dots
    Canvas {
        id: tone
        anchors.fill: parent
        opacity: root.drawn
        onWidthChanged: requestPaint()
        onPaint: {
            const ctx = getContext("2d");
            ctx.clearRect(0, 0, width, height);
            ctx.fillStyle = String(Lithic.fg3);
            for (let x = 6; x < 260; x += 4) {
                ctx.globalAlpha = 0.42 * Math.pow(1 - x / 260, 1.4);
                for (let y = 4; y < root.strip - 2; y += 4) {
                    if (x + y < root.cut + 4 || x + root.strip - y < root.cut + 4)
                        continue;
                    ctx.fillRect(x, y + root.lift, 1.4, 1.4);
                    ctx.fillRect(width - x - 1.4, y + root.lift, 1.4, 1.4);
                }
            }
            ctx.globalAlpha = 0.16;
            for (let x = 276; x < width - 268; x += 24) {
                const out = Math.max(x, width - x) - root.joint;
                if (out > -4 && out < 54)
                    continue;
                for (let y = 11; y < root.strip; y += 24)
                    ctx.fillRect(x, y + (out > 0 ? root.lift : 0), 1, 1);
            }
        }
        Connections {
            target: Lithic
            function onFg3Changed() { tone.requestPaint(); }
        }
        Connections {
            target: root
            function onJointChanged() { tone.requestPaint(); }
        }
    }

    // a register cross at the head of each side beam
    Repeater {
        model: [Qt.point(root.width - root.joint - 58, root.lift + 6), Qt.point(root.joint + 58, root.lift + 6)]
        Item {
            required property point modelData
            x: modelData.x
            y: modelData.y
            opacity: root.drawn
            Rectangle { x: -3; width: 7; height: 1; color: Lithic.fg3 }
            Rectangle { y: -3; width: 1; height: 7; color: Lithic.fg3 }
        }
    }
}
