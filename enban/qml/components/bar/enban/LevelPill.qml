import QtQuick
import Lithic

// The level that has just changed: a row of marks that light up to it. It comes
// out under the time, or under the window that is open there, and goes on its own.
Item {
    id: root
    // the window that is open
    property rect avoid: Qt.rect(0, 0, 0, 0)
    property real from: 50
    // the music window already shows the volume
    property bool hushed: false
    // and what changed there is not told again when it closes; the last change can
    // be heard a moment after
    property int told: -1
    function hush() { if (hushed || after.running) told = Levels.times; }
    onHushedChanged: { if (!hushed) after.restart(); hush(); }
    Timer { id: after; interval: 300 }
    Connections { target: Levels; function onTimesChanged() { root.hush(); } }
    readonly property bool wanted: Levels.shown && !(Levels.kind === "volume" && (hushed || after.running || told === Levels.times))
    readonly property alias moving: beat.running
    // there is something of it to see
    readonly property bool busy: wanted || come.value > 0
    readonly property real rest: avoid.width > 0 && avoid.x < x + width && avoid.x + avoid.width > x ? avoid.y + avoid.height + 10 : from
    readonly property real part: Levels.off ? 0 : Math.max(0, Math.min(1, Levels.value / Levels.most))
    readonly property color ink: Levels.kind === "volume" ? Tune.accent : EnInk.sel
    width: 300
    height: 50

    EnSpring { id: come; grain: 0.002 }
    EnSpring { id: level; grain: 0.002 }
    EnSpring { id: down }
    function aim() {
        if (come.value === 0) {
            // nobody saw it where it was
            [[level, part], [down, rest]].forEach(p => { p[0].to = p[1]; p[0].snap(); });
            if (!wanted && come.still)
                return;
        }
        come.send(wanted ? 1 : 0, 0, wanted ? 0.36 : 0.24, wanted && Prefs.s.bounce ? 0.78 : 1);
        level.send(part, 0, 0.22, 1);
        down.send(rest, 0, 0.4, 1);
        beat.start();
    }
    onWantedChanged: aim()
    onPartChanged: aim()
    onRestChanged: aim()
    EnBeat { id: beat; springs: [come, level, down] }

    Rectangle {
        objectName: "nivel"
        y: down.value - 26 * (1 - come.value)
        width: root.width
        height: root.height
        radius: 25
        visible: come.value > 0.004
        opacity: Math.max(0, Math.min(1, come.value * 1.4))
        scale: 0.86 + 0.14 * come.value
        color: EnInk.ground
        border { width: 1; color: EnInk.field }
        Glyph { x: 18; anchors.verticalCenter: parent.verticalCenter; name: Levels.icon; size: 20; filled: true; ink: Levels.off ? EnInk.fg3 : root.ink }
        Row {
            id: marks
            x: 52
            anchors.verticalCenter: parent.verticalCenter
            spacing: 3
            Repeater {
                model: 28
                Rectangle {
                    required property int index
                    // the one the level goes through is lit in part
                    readonly property real lit: Math.max(0, Math.min(1, level.value * 28 - index))
                    anchors.verticalCenter: parent.verticalCenter
                    width: 3
                    height: 8 + 12 * lit
                    radius: 1.5
                    color: Qt.tint(EnInk.lift, Qt.alpha(Levels.most > 1 && index * Levels.most / 28 >= 1 ? EnInk.amber : root.ink, lit))
                }
            }
        }
        EnText { objectName: "nivel-texto"; anchors.right: parent.right; anchors.rightMargin: 18; anchors.verticalCenter: parent.verticalCenter; font.pixelSize: Levels.off ? 11 : 14; font.weight: Font.Bold; font.features: { "tnum": 1 }; text: Levels.off ? "Mudo" : Math.round(Levels.value * 100) + "%" }
    }
}
