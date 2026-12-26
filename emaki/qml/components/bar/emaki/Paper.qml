import QtQuick
import shell.services as Ryoku
import Lithic

// The burning sheet. It redraws thirty times a second while something sounds,
// and not at all in silence.
ShaderEffect {
    id: root
    // the strip: how wide and how tall the sheet hangs when nothing is open
    property real stripWidth: width
    property real stripTall: 42
    property bool clock: true
    // the open window: its middle, and how far the sheet has come down for it
    property real windowX: 0
    property real windowWidth: 0
    property real windowTall: 0

    property real t: 0
    property real fed: 0
    property real power: 0
    readonly property vector2d size: Qt.vector2d(width, height)
    readonly property vector4d box: Qt.vector4d(windowX, 15 + windowTall / 2, windowWidth / 2, 15 + windowTall / 2)
    readonly property vector4d strip: Qt.vector4d(width / 2, stripWidth / 2, stripTall, clock ? 1 : 0)
    property vector4d lv0
    property vector4d lv1
    property vector4d lv2
    property vector4d lv3
    readonly property color paper: EmInk.paper
    readonly property color ink: EmInk.ink
    fragmentShader: Qt.resolvedUrl("paper.frag.qsb")

    readonly property bool listening: visible && Prefs.s.fire && AudioWatch.sounding && !Lithic.reduceMotion
    onListeningChanged: Ryoku.AudioBars.setActive(root, listening)
    Component.onCompleted: Ryoku.AudioBars.setActive(root, listening)
    Component.onDestruction: Ryoku.AudioBars.setActive(root, false)
    Connections {
        target: AudioWatch
        function onResumed() { Ryoku.AudioBars.setActive(root, root.listening); }
    }

    property var heat: new Array(16).fill(0)
    function step(dt) {
        const src = Ryoku.AudioBars.levels, n = root.listening && !Ryoku.AudioBars.silent ? src.length : 0;
        let peak = 0;
        const next = root.heat.map((was, i) => {
            // bass in the middle of the screen, treble at its ends
            const level = n > 0 ? Number(src[Math.floor(Math.abs(i - 7.5) / 7.5 * (n * 0.7 - 1))]) || 0 : 0;
            const want = Math.pow(Math.min(1, level * Prefs.s.soundGain / 100), 0.7);
            peak = Math.max(peak, want);
            const now = was + (want - was) * (1 - Math.exp(-dt * (want > was ? 10 : 3)));
            return now < 0.004 ? 0 : now;
        });
        const power = root.power + ((peak > 0.02 ? 1 : 0) - root.power) * (1 - Math.exp(-dt * 4));
        const out = peak <= 0.02 && power < 0.01 && !next.some(v => v > 0);
        // already out: nothing changes, so nothing is painted
        if (out && root.power === 0)
            return;
        root.power = out ? 0 : power;
        root.heat = next;
        root.fed += dt * root.power * 14;
        root.t += dt * root.power;
        root.lv0 = Qt.vector4d(next[0], next[1], next[2], next[3]);
        root.lv1 = Qt.vector4d(next[4], next[5], next[6], next[7]);
        root.lv2 = Qt.vector4d(next[8], next[9], next[10], next[11]);
        root.lv3 = Qt.vector4d(next[12], next[13], next[14], next[15]);
    }
    Timer {
        interval: 33
        repeat: true
        running: root.visible && (root.listening || root.power > 0)
        onTriggered: root.step(0.033)
    }
}
