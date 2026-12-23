import QtQuick
import QtQuick.Shapes
import Lithic
import "Kerf.js" as Kerf

// The paper a window is printed on, stepped like the bar: masthead with its ruler, registration dots
// and crosses, and a colophon. The page's content goes between them.
Item {
    id: root
    property int page: 1
    property int pages: 8
    property string place: ""
    property string gloss: ""
    property string code: ""
    // the height the sheet is heading to, so the marks do not redraw on the way
    property real fullHeight: height

    // 1 raises the left part of the sheet, -1 the right one, 0 neither; `lean` is
    // the same while it moves from one to another
    property int side: 1
    property real lean: side
    readonly property real tab: 0.52
    readonly property real step: Math.min(10, height / 4) * Math.abs(lean)
    readonly property bool round: Lithic.style.shape === "round"
    function outline(d) {
        const w = root.width - d, h = root.height - d, s = root.step, c = Math.min(8, root.height / 4);
        const top = Math.round(root.width * root.tab), low = Math.round(root.width * (1 - root.tab));
        const corners = [[d, d, c], [top - d / 2, d], [top + s - d / 2, s + d], [w, s + d, c], [w, h, c],
            [low + d / 2, h], [low - s + d / 2, h - s], [d, h - s, c]];
        return Kerf.trace(root.lean < 0 ? corners.map(p => [root.width - p[0], p[1], p[2]]).reverse() : corners, root.round, 4);
    }
    Shape {
        anchors.fill: parent
        preferredRendererType: Shape.CurveRenderer
        ShapePath { strokeColor: "transparent"; fillColor: Prefs.paper; PathSvg { path: root.outline(0) } }
        ShapePath { strokeWidth: 1; strokeColor: Lithic.mix(Lithic.vein, Lithic.fg3, 0.2); fillColor: "transparent"; PathSvg { path: root.outline(0.5) } }
    }

    Item {
        anchors.fill: parent
        clip: true

        Canvas {
            id: marks
            width: root.width
            height: root.fullHeight
            readonly property int side: root.side
            onSideChanged: requestPaint()
            onWidthChanged: requestPaint()
            onHeightChanged: requestPaint()
            onPaint: {
                const ctx = getContext("2d");
                ctx.clearRect(0, 0, width, height);
                ctx.fillStyle = String(Lithic.fg);
                for (let x = 24, i = 1; x < width - 8; x += 24, ++i)
                    for (let y = 55, j = 2; y < height - 14; y += 24, ++j) {
                        const plus = i % 4 === 0 && j % 4 === 0;
                        ctx.globalAlpha = plus ? 0.16 : 0.09;
                        ctx.fillRect(x, y, 1, 1);
                        if (plus) {
                            ctx.fillRect(x - 3, y, 7, 1);
                            ctx.fillRect(x, y - 3, 1, 7);
                        }
                    }
                ctx.fillStyle = String(Lithic.fg3);
                for (let x = 5; x < 230; x += 5)
                    for (let y = 53; y < Math.min(height - 14, 197); y += 5) {
                        const far = Math.hypot(x / 230, (y - 49) / 150);
                        if (far >= 1)
                            continue;
                        ctx.globalAlpha = 0.4 * (1 - far);
                        ctx.fillRect(x, y, 1.6, 1.6);
                    }
                ctx.globalAlpha = 0.6;
                const left = root.side < 0 ? 10 : 0, right = root.side > 0 ? 10 : 0;
                for (const [x, y] of [[15, 15 + left], [width - 16, 15 + right], [15, height - 16 - right], [width - 16, height - 16 - left]]) {
                    ctx.fillRect(x - 6, y, 13, 1);
                    ctx.fillRect(x, y - 6, 1, 13);
                }
            }
            Connections {
                target: Lithic
                function onFgChanged() { marks.requestPaint(); }
            }
        }

        // masthead
        Row {
            x: 30
            y: 8 + 10 * Math.max(0, -root.lean)
            spacing: 10
            Label { typeRole: "monoSm"; ink: Lithic.goldInk; text: "§ " + String(root.page).padStart(2, "0"); font.letterSpacing: 0.8 }
            Label { typeRole: "monoSm"; inkRole: "fg2"; text: root.place; stamp: true }
            Label { visible: Prefs.gloss; typeRole: "caption"; inkRole: "fg3"; text: root.gloss; font.pixelSize: 11; font.letterSpacing: 1 }
        }
        Label {
            anchors.right: parent.right
            anchors.rightMargin: 30
            y: 8 + 10 * Math.max(0, root.lean)
            typeRole: "monoSm"
            inkRole: "fg3"
            font.letterSpacing: 1.2
            text: "P " + String(root.page).padStart(2, "0") + "/" + String(root.pages).padStart(2, "0")
        }
        Ticks { id: ruler; x: 30; y: 37; width: root.width - 60 }
        Rectangle {
            x: ruler.x + (ruler.width - width) * (root.page - 1) / Math.max(1, root.pages - 1)
            y: ruler.y + ruler.height - 3
            width: 24
            height: 3
            color: Lithic.gold
            Behavior on x { NumberAnimation { duration: Prefs.ms(320); easing.type: Easing.BezierSpline; easing.bezierCurve: Lithic.curveMove } }
        }

        // colophon, on the lower part
        Row {
            x: root.side < 0 ? 30 : root.width - width - 30
            layoutDirection: root.side < 0 ? Qt.RightToLeft : Qt.LeftToRight
            y: root.fullHeight - 29
            spacing: 16
            Label { visible: Prefs.gloss; anchors.verticalCenter: parent.verticalCenter; typeRole: "caption"; inkRole: "fg3"; text: "力と美のために"; font.pixelSize: 11; font.letterSpacing: 2 }
            Barcode { anchors.verticalCenter: parent.verticalCenter; word: root.code }
        }
    }
}
