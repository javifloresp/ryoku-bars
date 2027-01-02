import QtQuick
import QtQuick.Shapes

// The last readings as a filled curve. It is drawn once for each reading.
Item {
    id: root
    property var values: []
    // the top of the scale; 0 takes the highest reading
    property real most: 1
    property color ink: WkInk.sel
    property bool under: false
    readonly property real peak: most > 0 ? most : Math.max(1, ...Array.from(values || []).map(Number))
    readonly property string line: {
        const v = Array.from(root.values || []).slice(-48), n = v.length;
        if (n < 2 || width <= 0)
            return "M0 0";
        const at = i => {
            const tall = Math.max(0, Math.min(1, (Number(v[i]) || 0) / root.peak)) * (height - 4);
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
}
