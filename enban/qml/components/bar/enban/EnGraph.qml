import QtQuick
import QtQuick.Shapes

// Readings as a filled curve. It is drawn once for each reading, and only while
// its page is still: what comes in the meantime waits.
Item {
    id: root
    property var values: []
    property bool calm: true
    property var held: []
    // the bottom of the scale
    property real least: 0
    function take() { if (calm) held = values; }
    onValuesChanged: take()
    onCalmChanged: take()
    Component.onCompleted: take()
    // the top of the scale; 0 takes the highest reading
    property real most: 1
    property color ink: EnInk.sel
    property bool under: false
    readonly property real peak: most > 0 ? most : Math.max(1, ...Array.from(held || []).map(Number))
    readonly property string line: {
        const v = Array.from(root.held || []).slice(-48), n = v.length;
        if (n < 2 || width <= 0)
            return "M0 0";
        const at = i => {
            const tall = Math.max(0, Math.min(1, ((Number(v[i]) || 0) - root.least) / Math.max(0.001, root.peak - root.least))) * (height - 4);
            return [i * width / (n - 1), root.under ? 2 + tall : height - 2 - tall];
        };
        let d = "M" + at(0).join(" ");
        for (let i = 1; i < n; i++) {
            const a = at(i - 1), b = at(i), m = (a[0] + b[0]) / 2;
            d += "C" + m + " " + a[1] + " " + m + " " + b[1] + " " + b.join(" ");
        }
        return d;
    }
    Shape {
        anchors.fill: parent
        opacity: root.line === "M0 0" ? 0 : 1
        Behavior on opacity { NumberAnimation { duration: Prefs.ms(260) } }
        preferredRendererType: Shape.CurveRenderer
        ShapePath {
            strokeColor: "transparent"
            fillGradient: LinearGradient {
                y1: root.under ? root.height : 0
                y2: root.under ? 0 : root.height
                GradientStop { position: 0; color: Qt.alpha(root.ink, 0.42) }
                GradientStop { position: 1; color: Qt.alpha(root.ink, 0.04) }
            }
            PathSvg { path: root.line + (root.line === "M0 0" ? "" : "L" + root.width + " " + (root.under ? 0 : root.height) + "L0 " + (root.under ? 0 : root.height) + "Z") }
        }
        ShapePath {
            strokeColor: root.ink
            strokeWidth: 2
            fillColor: "transparent"
            capStyle: ShapePath.RoundCap
            PathSvg { path: root.line }
        }
    }
    property string empty: ""
    EnTag { visible: root.line === "M0 0" && text !== ""; anchors.centerIn: parent; text: root.empty }
    // now
    Rectangle {
        readonly property real part: Math.max(0, Math.min(1, ((Number(Array.from(root.held || []).slice(-1)[0]) || 0) - root.least) / Math.max(0.001, root.peak - root.least)))
        visible: root.line !== "M0 0"
        x: root.width - 4
        y: (root.under ? 2 + part * (root.height - 4) : root.height - 2 - part * (root.height - 4)) - 4
        width: 8
        height: 8
        radius: 4
        color: root.ink
    }
}
