import QtQuick
import shell.services as Ryoku
import Lithic

// The hole. It redraws thirty times a second while something sounds, and not
// at all in silence.
ShaderEffect {
    id: root
    property real radius: 31
    property real middle: 27
    property real reach: 400
    property real open: 0

    property real t: 0
    property real loud: 0
    property real power: 0
    readonly property vector2d size: Qt.vector2d(width, height)
    readonly property color tint: TsInk.sel
    fragmentShader: Qt.resolvedUrl("hole.frag.qsb")

    readonly property bool listening: visible && Prefs.s.spin && AudioWatch.sounding && !Lithic.reduceMotion
    onListeningChanged: Ryoku.AudioBars.setActive(root, listening)
    Component.onCompleted: Ryoku.AudioBars.setActive(root, listening)
    Component.onDestruction: Ryoku.AudioBars.setActive(root, false)
    Connections {
        target: AudioWatch
        function onResumed() { Ryoku.AudioBars.setActive(root, root.listening); }
    }

    function step(dt) {
        const src = Ryoku.AudioBars.levels, n = root.listening && !Ryoku.AudioBars.silent ? src.length : 0;
        // the disc follows the low half, where the beat is
        const low = Math.ceil(n * 0.5);
        let sum = 0;
        for (let i = 0; i < low; ++i)
            sum += Number(src[i]) || 0;
        const want = low > 0 ? Math.pow(Math.min(1, sum / low * Prefs.s.soundGain / 100), 0.7) : 0;
        const loud = root.loud + (want - root.loud) * (1 - Math.exp(-dt * (want > root.loud ? 14 : 4)));
        const power = root.power + ((want > 0.02 ? 1 : 0) - root.power) * (1 - Math.exp(-dt * 3));
        // already still: nothing changes, so nothing is painted
        if (want <= 0.02 && power < 0.01) {
            if (root.power !== 0) {
                root.power = 0;
                root.loud = 0;
            }
            return;
        }
        root.power = power;
        root.loud = loud;
        root.t += dt * power * (0.5 + 1.6 * loud);
    }
    Timer {
        interval: 33
        repeat: true
        running: root.visible && (root.listening || root.power > 0)
        onTriggered: root.step(0.033)
    }
}
