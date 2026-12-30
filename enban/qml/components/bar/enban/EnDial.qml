import QtQuick
import QtQuick.Shapes

// A measure as a lit disc with its figure, and a band around it that fills. It
// goes to each new reading as everything else here does.
Item {
    id: root
    property real part: 0
    property bool alarm: false
    property string note: ""
    property real band: 8
    readonly property color tone: alarm ? EnInk.amber : EnInk.sel
    readonly property EnSpring turn: EnSpring { grain: 0.002 }
    width: 120
    height: width

    // from empty, as its page comes
    function lead(late) {
        turn.to = 0;
        turn.snap();
        turn.send(full, late, 0.8, 1);
        beat.start();
    }
    readonly property real full: Math.max(0, Math.min(1, part || 0))
    // out of sight it is just there
    onFullChanged: if (visible) { turn.send(full, 0, 0.5, 1); beat.start(); } else { turn.to = full; turn.snap(); }
    EnBeat { id: beat; springs: [root.turn] }

    Shape {
        anchors.fill: parent
        preferredRendererType: Shape.CurveRenderer
        ShapePath {
            strokeColor: Qt.tint(EnInk.card, Qt.alpha(root.tone, 0.2)); strokeWidth: root.band; fillColor: "transparent"
            PathAngleArc { centerX: root.width / 2; centerY: root.height / 2; radiusX: (root.width - root.band) / 2; radiusY: radiusX; startAngle: 0; sweepAngle: 360 }
        }
        ShapePath {
            strokeColor: root.tone; strokeWidth: root.band; fillColor: "transparent"; capStyle: ShapePath.RoundCap
            PathAngleArc { centerX: root.width / 2; centerY: root.height / 2; radiusX: (root.width - root.band) / 2; radiusY: radiusX; startAngle: -90; sweepAngle: Math.max(0.1, 359.9 * root.turn.value) }
        }
    }
    Rectangle {
        anchors.centerIn: parent
        width: parent.width - 2 * root.band - 10
        height: width
        radius: width / 2
        color: root.tone
        Column {
            anchors.centerIn: parent
            spacing: -2
            Row {
                anchors.horizontalCenter: parent.horizontalCenter
                EnText { id: figure; font.pixelSize: Math.round(root.width * 0.29); font.weight: Font.Bold; font.features: { "tnum": 1 }; color: EnInk.inkOnSel; text: Math.round((root.part || 0) * 100) }
                EnText { anchors.baseline: figure.baseline; font.pixelSize: Math.round(root.width * 0.13); font.weight: Font.Bold; color: EnInk.inkOnSel; text: "%" }
            }
            EnTag { visible: text !== ""; anchors.horizontalCenter: parent.horizontalCenter; color: EnInk.inkOnSel; text: root.note }
        }
    }
}
