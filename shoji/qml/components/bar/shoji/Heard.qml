pragma Singleton
import QtQuick
import Quickshell
import shell.services as Ryoku
import Lithic

// What sounds, in sixteen bands from the bass up: quick to rise and slow to
// fall. It steps thirty times a second while something sounds, and not at all
// in silence.
Singleton {
    id: root
    // how many lattices can be seen
    property int users: 0
    readonly property bool visible: users > 0
    property var heat: new Array(16).fill(0)
    property vector4d lv0
    property vector4d lv1
    property vector4d lv2
    property vector4d lv3
    property bool still: true

    readonly property bool listening: visible && Prefs.s.lattice && AudioWatch.sounding && !Lithic.reduceMotion
    onListeningChanged: Ryoku.AudioBars.setActive(root, listening)
    Connections {
        target: AudioWatch
        function onResumed() { Ryoku.AudioBars.setActive(root, root.listening); }
    }
    function step(dt) {
        const src = Ryoku.AudioBars.levels, n = root.listening && !Ryoku.AudioBars.silent ? src.length : 0;
        let peak = 0;
        const next = root.heat.map((was, i) => {
            const level = n > 0 ? Number(src[Math.floor(i / 15 * (n * 0.7 - 1))]) || 0 : 0;
            const want = Math.pow(Math.min(1, level * Prefs.s.soundGain / 100), 0.8);
            const now = was + (want - was) * (1 - Math.exp(-dt * (want > was ? 16 : 5)));
            peak = Math.max(peak, now);
            return now < 0.004 ? 0 : now;
        });
        if (peak < 0.004 && root.still)
            return;
        root.still = peak < 0.004;
        root.heat = next;
        root.lv0 = Qt.vector4d(next[0], next[1], next[2], next[3]);
        root.lv1 = Qt.vector4d(next[4], next[5], next[6], next[7]);
        root.lv2 = Qt.vector4d(next[8], next[9], next[10], next[11]);
        root.lv3 = Qt.vector4d(next[12], next[13], next[14], next[15]);
    }
    Timer { interval: 33; repeat: true; running: root.visible && (root.listening || !root.still); onTriggered: root.step(0.033) }
}
