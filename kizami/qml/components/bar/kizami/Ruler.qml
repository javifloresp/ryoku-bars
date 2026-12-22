import QtQuick
import shell.services as Ryoku
import Lithic

// The bar's lower edge: a tick every 8 px, every fifth taller, and the sound
// lifts them. The stretch under an open window lights up, an arriving notice
// runs along it, and a part at its limit turns amber. It asks for frames only
// while something moves.
Item {
    id: root
    // the right joint, mirrored on the left, and how much lower the sides hang
    property real joint: 0
    property real strip: 46
    property real lift: 10
    // [from, to] lit under the open window; empty when from >= to
    property real litFrom: 0
    property real litTo: 0
    property bool lit: false
    // stretches at their limit: [{ from, to }]
    property var hot: []
    // how much of the ruler has been cut, 0 to 1
    property real cutTo: 1

    readonly property bool listening: visible && Prefs.s.soundRuler && !Lithic.reduceMotion && AudioWatch.sounding
    readonly property var places: {
        const out = [];
        for (let x = 16, i = 0; x < root.width - 8; x += 8, ++i) {
            const past = Math.max(x, root.width - x) - root.joint;
            if (Math.abs(past) < 6)
                continue;
            out.push({ x: x, base: root.strip + (past > 0 ? root.lift : 0) - 1, rest: i % 5 ? 3 : 6 });
        }
        return out;
    }

    property real crest: -1000
    property real target: 0
    property real shownFrom: 0
    property real shownTo: 0

    // a notice runs from the left end to `x`
    function run(x) {
        if (Lithic.reduceMotion)
            return;
        root.target = x;
        wave.restart();
    }
    function lightFrom(from, to) {
        root.shownFrom = from;
        root.shownTo = to;
    }

    SequentialAnimation {
        id: wave
        NumberAnimation { target: root; property: "crest"; from: 0; to: root.target; duration: Prefs.ms(560); easing.type: Easing.InOutQuad }
        PropertyAction { target: root; property: "crest"; value: -1000 }
    }

    onListeningChanged: Ryoku.AudioBars.setActive(root, listening)
    Component.onCompleted: Ryoku.AudioBars.setActive(root, listening)
    Component.onDestruction: Ryoku.AudioBars.setActive(root, false)
    Connections {
        target: AudioWatch
        function onResumed() { Ryoku.AudioBars.setActive(root, root.listening); }
    }

    property bool settled: false
    function wake() { root.settled = false; }
    onCrestChanged: wake()
    onLitChanged: wake()
    onLitFromChanged: wake()
    onLitToChanged: wake()
    onHotChanged: wake()
    onPlacesChanged: wake()
    onCutToChanged: wake()

    // bass in the middle of the bar, treble at its ends, over the lower 70 %
    function level(x) {
        const src = Ryoku.AudioBars.levels, n = src.length;
        if (!root.listening || n === 0 || Ryoku.AudioBars.silent)
            return 0;
        const at = Math.abs(x - root.width / 2) / (root.width / 2) * (n * 0.7 - 1);
        const i = Math.floor(at), f = at - i;
        const v = (Number(src[i]) || 0) * (1 - f) + (Number(src[Math.min(n - 1, i + 1)]) || 0) * f;
        return Math.pow(Math.min(1, v * Prefs.s.soundGain / 100), 0.7);
    }

    FrameAnimation {
        running: root.visible && (root.listening || !root.settled)
        onTriggered: {
            const close = Lithic.reduceMotion ? 1 : 1 - Math.exp(-frameTime / 0.07);
            const follow = Lithic.reduceMotion ? 1 : 1 - Math.exp(-frameTime / 0.045);
            root.shownFrom += (root.litFrom - root.shownFrom) * close;
            root.shownTo += (root.litTo - root.shownTo) * close;
            let still = Math.abs(root.litFrom - root.shownFrom) < 0.5 && Math.abs(root.litTo - root.shownTo) < 0.5;
            for (let i = 0; i < ticks.count; ++i) {
                const tick = ticks.itemAt(i);
                if (!tick)
                    continue;
                const p = tick.modelData, near = Math.exp(-Math.pow((p.x - root.crest) / 34, 2));
                const want = p.x > root.cutTo * root.width ? 0 : Math.min(9, p.rest + root.level(p.x) * 7 + near * 9);
                const next = tick.tall + (want - tick.tall) * follow;
                if (Math.abs(want - next) > 0.05)
                    still = false;
                tick.tall = Math.abs(want - next) > 0.05 ? next : want;
                tick.tone = root.hot.some(h => p.x > h.from && p.x < h.to) ? 2
                    : near > 0.2 || root.lit && p.x > root.shownFrom && p.x < root.shownTo ? 1 : 0;
            }
            root.settled = still;
        }
    }

    Repeater {
        id: ticks
        model: root.places
        Rectangle {
            required property var modelData
            property real tall: 0
            property int tone: 0
            x: modelData.x
            y: modelData.base - tall
            width: 1
            height: tall
            color: tone === 2 ? Lithic.amber : tone === 1 ? Lithic.gold : Lithic.mix(Lithic.vein, Lithic.fg3, 0.6)
        }
    }
}
