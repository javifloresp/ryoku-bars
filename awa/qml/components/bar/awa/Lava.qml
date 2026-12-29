import QtQuick
import shell.services as Ryoku

// The drops that the bass pushes out of the pill. The pill pulls them back; one
// that goes too far comes loose, drifts and melts away. In silence nothing here
// is drawn.
Item {
    id: root
    property bool on: false
    property bool down: false
    // the pill: its width, its height and where its top is
    property real pillWide: 400
    property real pillTall: 38
    property real pillTop: 6
    // what is free at each side of it
    property real roomLeft: 170
    property real roomRight: 170

    readonly property real pull: 3.4
    readonly property real drag: 2.1
    readonly property real loose: 34
    readonly property real melting: 1.4
    property var drops: Array.from({ length: 8 }, (_, i) => ({ at: (i + 0.5) / 8, far: 0, speed: 0, r: 8 + i * 5 % 8 * 0.75, phase: i * 2.4, gone: 0, share: 0 }))
    property bool still: true
    property real time: 0
    property real heard: 0
    property bool rising: false

    onOnChanged: Ryoku.AudioBars.setActive(root, on)
    Component.onDestruction: Ryoku.AudioBars.setActive(root, false)

    // a beat is a rise of the bass, and what it pushes is as much as it rises
    Connections {
        target: Tune
        enabled: root.on
        function onBassChanged() {
            const rise = Tune.bass - root.heard;
            root.heard = Tune.bass;
            if (rise < 0.03) {
                root.rising = rise > 0 && root.rising;
                return;
            }
            if (!root.rising) {
                // the ones closest to the pill, so they take turns
                const ready = root.drops.filter(d => d.gone === 0).map(d => [d.far + Math.random() * 12, d]).sort((a, b) => a[0] - b[0]);
                root.drops.forEach(d => d.share = 0);
                ready.slice(0, 3).forEach(d => d[1].share = 0.7 + Math.random() * 0.4);
                root.rising = true;
            }
            root.drops.forEach(d => { if (d.gone === 0) d.speed += rise * 215 * d.share; });
            root.still = false;
        }
    }
    AwSpring { id: puff; response: 0.3; damping: 0.5; grain: 0.004; to: root.on ? Tune.bass : 0 }

    function step(dt) {
        root.time += dt;
        puff.step(dt);
        let still = puff.still, away = root.drops.filter(d => d.gone > 0).length;
        for (const d of root.drops) {
            if (d.gone > 0) {
                d.gone += dt;
                d.speed += (9 - d.speed) * (1 - Math.exp(-dt / 0.16));
                d.far += d.speed * dt;
                if (d.gone > root.melting) {
                    d.far = d.speed = d.gone = d.share = 0;
                    d.at = Math.random();
                }
            } else if (d.far > 0 || d.speed !== 0) {
                d.speed += (-root.pull * d.far - root.drag * d.speed) * dt;
                d.far = Math.max(0, d.far + d.speed * dt);
                if (d.far > root.loose && root.heard > 0.3 && away < 3) {
                    d.gone = dt;
                    away++;
                } else if (d.far < 0.4 && Math.abs(d.speed) < 3) {
                    d.far = d.speed = 0;
                }
            }
            still = still && d.far === 0 && d.speed === 0;
        }
        for (let i = 0; i < 8; i++)
            shape["g" + i] = root.place(root.drops[i]);
        root.still = still;
    }
    function place(d) {
        if (d.far === 0)
            return Qt.vector4d(0, 0, 0, 0);
        const r = d.r * (d.gone > 0 ? 1 - Math.pow(d.gone / root.melting, 3) : 1) * (1 + puff.value * 0.2);
        const sway = Math.sin(d.phase + root.time * 1.7) * Math.min(7, d.far * 0.2), middle = root.pillTop + root.pillTall / 2;
        if (root.down)
            return Qt.vector4d(root.width / 2 + (d.at - 0.5) * (root.pillWide - 66) + sway, middle + d.far, r, 0);
        const left = d.at < 0.5, room = left ? root.roomLeft : root.roomRight;
        const far = d.far * Math.max(0, Math.min(1.7, (room - 10) / 85));
        return Qt.vector4d(root.width / 2 + (left ? -1 : 1) * (root.pillWide / 2 - 18 + far), middle + sway * 0.7, r, 0);
    }
    FrameAnimation {
        running: root.visible && !(root.still && puff.still)
        onTriggered: root.step(Math.max(0.002, Math.min(1 / 30, frameTime)))
    }

    ShaderEffect {
        id: shape
        anchors.fill: parent
        visible: opacity > 0 && !(root.still && puff.still)
        opacity: root.on ? 1 : 0
        Behavior on opacity { NumberAnimation { duration: Prefs.ms(140) } }
        property real swell: Math.max(0, puff.value) * 1.8
        readonly property vector2d size: Qt.vector2d(width, height)
        readonly property vector4d pill: Qt.vector4d(width / 2, root.pillTop + root.pillTall / 2, (root.pillWide - root.pillTall) / 2, root.pillTall / 2)
        property color ground: AwInk.ground
        property color tint: Tune.accent
        property vector4d g0
        property vector4d g1
        property vector4d g2
        property vector4d g3
        property vector4d g4
        property vector4d g5
        property vector4d g6
        property vector4d g7
        fragmentShader: Qt.resolvedUrl("lava.frag.qsb")
    }
}
