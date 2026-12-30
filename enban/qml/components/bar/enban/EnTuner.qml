import QtQuick
import shell.services as Ryoku
import Lithic

// The ten bands of the equalizer. A preset is a bolt that crosses them, and each
// one jumps to its place as it is hit. What changes from outside just glides.
Item {
    id: root
    property bool live: false
    // how far in the page has brought it: the bands grow with it, left to right
    property real at: 1
    property color ink: Tune.accent
    readonly property var eq: Ryoku.Equalizer
    readonly property int range: eq.range
    readonly property var gains: Array.from({ length: 10 }, (_, i) => Number(eq.gains[i]) || 0)
    readonly property alias moving: beat.running
    // for the test
    readonly property bool striking: bolts.some(b => b.alive)
    // enough for the ones that go out while another runs
    readonly property var bolts: [boltA, boltB, boltC, boltD]
    // the one the bands wait for
    property EnBolt front: boltA
    readonly property var levels: Array.from({ length: bands.count }, (_, i) => bands.itemAt(i)).filter(b => b)
    readonly property real tall: 110
    implicitHeight: tall + 20

    // What Ryoku's presets are worth. The service only learns it when its script
    // answers, half a second later; the bolt needs it now, and the answer rules.
    readonly property var curves: ({
        Flat: [0, 0, 0, 0, 0, 0, 0, 0, 0, 0],
        Bass: [5, 7, 5, 2, 1, 0, 0, 0, 1, 2],
        Treble: [-2, -1, 0, 1, 2, 3, 4, 5, 6, 6],
        Vocal: [-2, -1, 1, 3, 5, 5, 4, 2, 1, 0],
        Pop: [2, 4, 2, 0, 1, 2, 4, 2, 1, 2],
        Rock: [5, 4, 2, -1, -2, -1, 2, 4, 5, 6],
        Jazz: [3, 3, 1, 1, 1, 1, 2, 1, 2, 3],
        Classic: [0, 1, 2, 2, 2, 2, 1, 2, 3, 4]
    })

    function part(db) { return (Math.max(-range, Math.min(range, db)) + range) / (2 * range); }
    function choose(name) {
        const curve = curves[name];
        const bolt = live && !Prefs.calm && !Lithic.reduceMotion;
        if (bolt)
            levels.forEach(b => b.waiting = true);
        eq.applyPreset(name);
        if (curve) {
            eq.gains = curve.slice();
            // the flat one lets go of the filter
            eq.on = name !== "Flat";
        }
        if (!bolt)
            return;
        // the last bolt goes out by itself while this one runs, in the place of the
        // faintest of the others
        const next = bolts.filter(b => b !== front).reduce((a, b) => b.fade < a.fade ? b : a);
        front.drop();
        front = next;
        next.strike((curve || gains).map(db => tall * (1 - part(db))));
        beat.start();
    }
    function follow() {
        let any = false;
        levels.forEach((b, i) => {
            const to = b.held ? b.hand : gains[i];
            if (b.waiting || b.level.to === to)
                return;
            b.level.send(to, 0, b.held ? 0.1 : 0.32, 1);
            any = true;
        });
        if (!live)
            settle();
        else if (any)
            beat.start();
    }
    // with nobody looking there is no movement
    function settle() {
        bolts.forEach(b => b.drop());
        levels.forEach((b, i) => { b.waiting = false; b.level.to = gains[i]; b.level.snap(); });
    }
    onGainsChanged: follow()
    onLiveChanged: settle()
    Component.onCompleted: settle()

    EnBeat {
        id: beat
        springs: root.levels.map(b => b.level).concat(root.levels.map(b => b.flash))
        busy: root.striking
        onStepped: dt => {
            for (const bolt of root.bolts)
                if (bolt.alive)
                    bolt.age += dt;
            root.levels.forEach((b, i) => {
                if (b.waiting && (root.front.run >= (i + 0.5) / 10 || !root.front.alive))
                    b.hit();
            });
        }
    }

    // where nothing is added or taken
    Rectangle { y: root.tall / 2; width: parent.width; height: 1; color: EnInk.lift; opacity: 0.6 * Math.min(1, Math.max(0, root.at)) }
    Repeater {
        id: bands
        model: 10
        Item {
            id: band
            required property int index
            objectName: "banda-" + index
            readonly property EnSpring level: EnSpring { grain: 0.02 }
            readonly property EnSpring flash: EnSpring { grain: 0.01 }
            // the bolt has yet to come by
            property bool waiting: false
            // while it is held it stays with the hand, whatever comes from outside
            readonly property alias held: pull.pressed
            property real hand: 0
            readonly property real gain: held ? hand : root.gains[index]
            readonly property real full: Math.max(0, Math.min(1, root.part(level.value) * Math.max(0, root.at * (1 + index * 0.08) - index * 0.08)))
            function hit() {
                waiting = false;
                level.send(root.gains[index], 0, 0.3, Prefs.s.bounce ? 0.5 : 1);
                flash.value = 1;
                flash.send(0, 0, 0.55, 1);
            }
            x: index * width
            width: root.width / 10
            height: root.implicitHeight
            Rectangle { anchors.horizontalCenter: parent.horizontalCenter; y: -6; width: 26; height: root.tall + 12; radius: 13; visible: opacity > 0; color: root.ink; opacity: 0.28 * band.flash.value }
            Rectangle { anchors.horizontalCenter: parent.horizontalCenter; width: 8; height: root.tall; radius: 4; color: EnInk.field }
            Rectangle {
                anchors.horizontalCenter: parent.horizontalCenter
                y: root.tall - height
                width: 8
                height: Math.max(8, root.tall * band.full)
                radius: 4
                color: Qt.tint(root.eq.on ? root.ink : EnInk.lift, Qt.rgba(1, 1, 1, 0.7 * band.flash.value))
            }
            Rectangle {
                anchors.horizontalCenter: parent.horizontalCenter
                y: root.tall * (1 - band.full) - height / 2
                width: 16
                height: 16
                radius: 8
                scale: 1 + 0.35 * band.flash.value + (pull.pressed ? 0.2 : 0)
                color: root.eq.on ? EnInk.fg : EnInk.fg3
            }
            EnTag {
                anchors.horizontalCenter: parent.horizontalCenter
                y: root.tall + 8
                font.features: { "tnum": 1 }
                color: pull.pressed || pull.containsMouse ? EnInk.fg : EnInk.fg3
                text: pull.pressed || pull.containsMouse ? (band.gain > 0 ? "+" : band.gain < 0 ? "−" : "") + Math.abs(band.gain) : root.eq.bandLabels[band.index]
            }
            MouseArea {
                id: pull
                anchors.fill: parent
                hoverEnabled: true
                preventStealing: true
                cursorShape: Qt.PointingHandCursor
                function go(y) {
                    const db = Math.round(root.range * (1 - 2 * Math.max(0, Math.min(1, y / root.tall))));
                    band.waiting = false;
                    band.hand = db;
                    if (db !== root.gains[band.index])
                        root.eq.setBand(band.index, db);
                    else
                        root.follow();
                }
                // the label is not part of the track
                onPressed: mouse => { if (mouse.y > root.tall + 6) mouse.accepted = false; else go(mouse.y); }
                onPositionChanged: mouse => { if (pressed) go(mouse.y); }
                // what it was left at is what counts
                onReleased: if (band.hand !== root.gains[band.index]) root.eq.setBand(band.index, band.hand)
                onCanceled: root.follow()
            }
        }
    }
    component Bolt: EnBolt { x: -pad; y: -pad; width: root.width + 2 * pad; height: root.tall + 2 * pad; ink: root.ink }
    Bolt { id: boltA }
    Bolt { id: boltB }
    Bolt { id: boltC }
    Bolt { id: boltD }
}
