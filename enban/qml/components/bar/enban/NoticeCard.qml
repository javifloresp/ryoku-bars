import QtQuick
import QtQuick.Shapes

// One place in the column of notices. It keeps what its notice said, which the
// sender can take back while the card is still leaving. The ring around its
// record runs out with its time; who waits for you keeps it whole.
Item {
    id: root
    // -1 is a free place
    property int nid: -1
    property bool leaving: false
    property var said: ({ app: "", title: "", body: "", waits: false, life: 0, sign: "notifications", since: 0, face: "", opens: false, buttons: [] })
    readonly property bool shown: nid !== -1 && !leaving
    readonly property color ink: said.waits ? EnInk.amber : EnInk.sel
    // the height it asks for; the one it has goes there with a spring
    readonly property real need: Math.max(76, 16 + words.height + (said.buttons.length > 0 ? 12 + answers.height : 0) + 16)
    readonly property EnSpring come: EnSpring { grain: 0.002 }
    readonly property EnSpring high: EnSpring {}
    readonly property EnSpring tall: EnSpring {}
    readonly property var springs: [come, high, tall, art.spring, words.spring, answers.spring]

    function read(what) {
        said = what;
        // the column places the next one with the height this one has now
        answers.children[0].forceLayout();
    }
    function take(id, what, y, late) {
        nid = id;
        leaving = false;
        minutes = 0;
        read(what);
        springs.forEach(s => { s.wait = 0; s.to = 0; s.snap(); });
        [[high, y], [tall, need]].forEach(p => { p[0].to = p[1]; p[0].snap(); });
        const soft = Prefs.s.bounce;
        come.send(1, late, 0.46, soft ? 0.76 : 1);
        [art, words, answers].forEach((p, i) => p.spring.send(1, late + 0.09 + i * 0.05, 0.42, soft ? 0.8 : 1));
        moved = Date.now();
    }
    function move(y) {
        if (Math.abs(high.to - y) > 0.5) {
            high.send(y, 0, 0.42, Prefs.s.bounce ? 0.84 : 1);
            moved = Date.now();
        }
        if (Math.abs(tall.to - need) > 0.5)
            tall.send(need, 0, 0.36, 1);
    }
    function leave() {
        leaving = true;
        [answers, words, art].forEach((p, i) => p.spring.send(0, i * 0.01, 0.13, 1));
        come.send(0, 0.03, 0.24, 1);
    }

    // one that has just come or moved takes no press: you may have been aiming at
    // the one that was there
    property double moved: 0
    function press(key) {
        if (shown && Date.now() - moved >= 400)
            Notices.answer(nid, key);
    }
    property int minutes: 0
    Timer { interval: 60000; repeat: true; running: root.shown && root.said.life === 0; onTriggered: root.minutes = Math.floor((Date.now() - root.said.since) / 60000) }

    y: high.value
    width: 400
    height: Math.max(1, tall.value)
    visible: come.value > 0.004
    enabled: shown
    opacity: Math.max(0, Math.min(1, come.value * 1.6))
    scale: 0.9 + 0.1 * come.value
    transformOrigin: Item.Right
    transform: Translate { x: 90 * (1 - root.come.value) }

    HoverHandler { id: over; onHoveredChanged: Notices.hold(root, hovered) }
    onShownChanged: if (!shown) Notices.hold(root, false); else if (over.hovered) Notices.hold(root, true)
    Component.onDestruction: Notices.hold(root, false)

    Rectangle {
        anchors.fill: parent
        radius: 24
        color: EnInk.ground
        border { width: 1; color: EnInk.field }
        Rectangle {
            visible: root.said.waits
            anchors.fill: parent
            radius: parent.radius
            gradient: Gradient {
                GradientStop { position: 0; color: Qt.alpha(EnInk.amber, 0.2) }
                GradientStop { position: 0.8; color: Qt.alpha(EnInk.amber, 0) }
            }
        }
        TapHandler { enabled: root.said.opens && !root.said.waits; gesturePolicy: TapHandler.ReleaseWithinBounds; onTapped: root.press("default") }
    }
    Piece {
        id: art
        x: 16
        y: 16
        width: 44
        height: 44
        rise: 0
        scale: 0.6 + 0.4 * at
        NoticeFace { anchors.centerIn: parent; width: 36; height: 36; face: root.said.face; icon: root.said.sign; ink: root.ink }
        Shape {
            id: ring
            anchors.fill: parent
            preferredRendererType: Shape.CurveRenderer
            ShapePath {
                strokeColor: root.ink
                strokeWidth: 2
                fillColor: "transparent"
                capStyle: ShapePath.RoundCap
                PathAngleArc { centerX: 22; centerY: 22; radiusX: 21; radiusY: 21; startAngle: -90; sweepAngle: -360 * (1 - (root.said.life > 0 && root.nid !== -1 ? Notices.spent[root.nid] ?? (root.leaving ? 1 : 0) : 0)) }
            }
        }
    }
    Piece {
        id: words
        x: 74
        y: 16
        width: root.width - x - 52
        // added up here and not by the column, which does it a moment later
        height: who.implicitHeight + 2 + title.implicitHeight + (body.text !== "" ? 2 + body.implicitHeight : 0)
        Column {
            width: parent.width
            spacing: 2
            EnTag { id: who; width: parent.width; color: root.said.waits ? EnInk.amber : EnInk.fg3; text: root.said.app + (root.said.waits ? " · te espera" + (root.minutes > 0 ? " hace " + root.minutes + " min" : "") : "") }
            // a question is read whole
            EnText { id: title; width: parent.width; font.pixelSize: 15; font.weight: Font.DemiBold; wrapMode: Text.Wrap; maximumLineCount: root.said.waits ? 5 : 2; text: root.said.title }
            EnText { id: body; objectName: "cuerpo"; width: parent.width; visible: text !== ""; color: EnInk.fg2; wrapMode: Text.Wrap; maximumLineCount: root.said.waits ? 14 : 3; text: root.said.body }
        }
    }
    EnRound { objectName: "aviso-cerrar"; anchors.right: parent.right; anchors.rightMargin: 12; y: 12; width: 28; height: 28; radius: 14; icon: "close"; opacity: words.at; onClicked: root.press("") }
    Piece {
        id: answers
        x: 74
        y: words.y + words.height + 12
        width: root.width - x - 16
        height: children[0].height
        Flow {
            width: parent.width
            spacing: 6
            Repeater {
                model: root.said.buttons
                Rectangle {
                    id: button
                    required property var modelData
                    required property int index
                    // the first answer is the one that is lit
                    readonly property bool main: index === 0
                    objectName: "respuesta-" + modelData.key
                    width: Math.min(answers.width, label.implicitWidth + 26)
                    height: 30
                    radius: 11
                    color: main ? near.hovered ? Qt.lighter(root.ink, 1.12) : root.ink : near.hovered ? EnInk.lift : EnInk.field
                    EnText { id: label; anchors.centerIn: parent; width: Math.min(implicitWidth, parent.width - 20); font.pixelSize: 12; font.weight: Font.DemiBold; color: button.main ? EnInk.inkOnSel : EnInk.fg; text: button.modelData.text }
                    HoverHandler { id: near; cursorShape: Qt.PointingHandCursor }
                    TapHandler { gesturePolicy: TapHandler.ReleaseWithinBounds; onTapped: root.press(button.modelData.key) }
                }
            }
        }
    }
}
