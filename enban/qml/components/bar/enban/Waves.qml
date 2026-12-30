import QtQuick

// The sound as low water along the bottom of the desktop. It leaves the middle
// to the dock and closes over it when the dock goes away.
Item {
    id: root
    property string screenName: ""
    readonly property DockLane dock: DockLane { screenName: root.screenName }
    readonly property bool wanted: Prefs.s.waves && !dock.fullscreen
    readonly property bool wet: loud.some(v => v > 0)
    // from the middle to the shore; closed, the shore is behind the middle
    readonly property real shore: 150
    readonly property real mouth: dock.up ? dock.wide / 2 + 24 : -shore
    readonly property alias lane: side.value
    readonly property alias moving: beat.running
    property var loud: new Array(8).fill(0)
    property real time: 0
    implicitHeight: 72

    onWantedChanged: { Tune.watch(root, wanted); aim(); }
    onMouthChanged: aim()
    Component.onCompleted: { Tune.watch(root, wanted); side.to = mouth; side.snap(); show.to = wanted ? 1 : 0; show.snap(); }
    Component.onDestruction: Tune.watch(root, false)

    EnSpring { id: side; grain: 0.2 }
    EnSpring { id: show; grain: 0.004 }
    function aim() {
        side.send(mouth, 0, 0.6, 1);
        show.send(wanted ? 1 : 0, 0, wanted ? 0.5 : 0.2, 1);
        // nothing to see move
        if (!wet || Prefs.calm) {
            [side, show].forEach(s => { s.wait = 0; s.snap(); });
            return;
        }
        beat.start();
    }
    FrameAnimation {
        id: beat
        onTriggered: {
            const dt = Math.min(1 / 30, frameTime) / Prefs.k;
            side.step(dt);
            show.step(dt);
            if (side.still && show.still)
                stop();
        }
    }

    // it moves with each reading of the sound and has no clock of its own
    Connections {
        target: Tune
        enabled: root.wanted || show.value > 0
        function onHeatChanged() {
            const still = Tune.flat && !Tune.listening;
            if (still && !root.wet)
                return;
            const next = root.loud.map((was, i) => {
                const from = Tune.rays / 2 + Math.floor(i * 3.75);
                const want = Tune.heat.slice(from, from + 4).reduce((a, b) => a + b, 0) / 4 * (1 + i * 0.12);
                const now = was + (Math.min(1, want) - was) * 0.24;
                return now < 0.008 ? 0 : now;
            });
            if (!root.wet && !next.some(v => v > 0))
                return;
            root.loud = next;
            // every layer is back where it was after this long
            root.time = (root.time + 0.033) % (20 * Math.PI);
        }
    }
    // the reading may stop a moment before the water is down
    Connections { target: Tune; function onListeningChanged() { if (!Tune.listening) dry.restart(); else dry.stop(); } }
    Timer { id: dry; interval: 3000; onTriggered: if (root.wet) root.loud = new Array(8).fill(0) }

    ShaderEffect {
        objectName: "ondas"
        anchors.fill: parent
        visible: root.wet && show.value > 0
        opacity: show.value
        property real time: root.time
        property real lane: side.value
        property real shore: root.shore
        property vector2d size: Qt.vector2d(width, height)
        property color ink: Tune.accent
        property vector4d near: Qt.vector4d(root.loud[0], root.loud[1], root.loud[2], root.loud[3])
        property vector4d far: Qt.vector4d(root.loud[4], root.loud[5], root.loud[6], root.loud[7])
        fragmentShader: "waves.frag.qsb"
        Behavior on ink { ColorAnimation { duration: Prefs.ms(600) } }
    }
}
