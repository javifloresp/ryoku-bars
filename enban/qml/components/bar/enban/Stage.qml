import QtQuick
import Lithic

// The one window of the bar, and the record. There is a single frame: it grows
// from what was pressed, and to show another thing it travels there instead of
// closing. The record is carried apart, so it can leave the window and go back
// to the desktop while the frame is on its way.
//
// The surface that holds it always has the room; only what is drawn inside moves.
// Everything is a spring stepped by one clock, so a change of mind bends it.
Item {
    id: root
    property real roomWide: 2560
    property real barTall: 40
    // the signs of the bar, by name, in the coordinates of the screen
    property var signs: ({})
    // there are windows over the record on the desktop
    property bool covered: false
    readonly property real gap: 10
    readonly property real needTall: barTall + gap + Math.max(...pages.map(p => p.implicitHeight)) + 40
    width: roomWide
    height: needTall

    property bool open: false
    property string at: "music"
    readonly property string section: open ? at : ""
    // the sign that was pressed, if it is not the section's own
    property string via: ""
    // A page has its springs, in the order they come, and takes its keys. If it
    // wants, it also has lead(late), to come in its own way; loose, springs that
    // do not come and go with it; stirred, to ask for the clock; and done, to close.
    readonly property var sheets: ({ music: music, day: day, system: system, claude: claude, tsuba: tsuba, net: net, notices: notices, walls: walls, power: power })
    // as they are along the bar, which is how Tab goes; it passes over the ones that
    // have no sign there
    readonly property var order: ["music", "day", "system", "claude", "tsuba", "net", "notices", "walls", "power"]
    readonly property Item page: sheets[at]
    readonly property var pages: order.map(key => sheets[key])
    readonly property alias moving: beat.running
    // for the test
    readonly property alias tick: beat.tick
    readonly property var edges: [bx, by, bw, bh, dx, dy, ds]

    // the record on the desktop
    readonly property real restSize: Prefs.s.discSize
    readonly property point rest: Qt.point(Prefs.s.discX + restSize / 2, barTall + Prefs.s.discY + restSize / 2)

    function goal(key) {
        const p = sheets[key], o = held;
        // the music keeps to its corner wherever the record is; the rest, under its sign
        const x = key === "music" ? gap : Math.max(gap, Math.min(roomWide - p.implicitWidth - gap, o.x + o.width / 2 - p.implicitWidth / 2));
        return Qt.rect(Math.round(x), barTall + gap, p.implicitWidth, p.implicitHeight);
    }
    // where it comes out of, and goes back into: a touch less than the record,
    // which hides it, or the sign in the bar
    function origin(key) {
        const s = restSize - 6;
        if (key === "music" && via === "")
            return Qt.rect(rest.x - s / 2, rest.y - s / 2, s, s);
        // a sign that went away meanwhile: back to where it was
        return signs[via || key] || held;
    }
    readonly property rect reach: open ? goal(at) : Qt.rect(0, 0, 0, 0)
    // The signs move with what they say. The window stays under where its own was
    // when it was pressed, and looks for it again to go back.
    property rect held: Qt.rect(roomWide - 200, 5, 120, 30)
    readonly property rect from: origin(at)
    onFromChanged: if (!open) aim()
    // another screen under it: that place is no more
    onRoomWideChanged: Qt.callLater(() => { root.held = root.signs[root.via || root.at] || Qt.rect(root.roomWide - 200, 5, 120, 30); root.aim(); })
    onRestChanged: aim()
    onRestSizeChanged: aim()

    EnSpring { id: bx }
    EnSpring { id: by }
    EnSpring { id: bw }
    EnSpring { id: bh }
    EnSpring { id: full; grain: 0.002 }
    // the middle of the record and its size
    EnSpring { id: dx; grain: 0.1 }
    EnSpring { id: dy; grain: 0.1 }
    EnSpring { id: ds; grain: 0.05 }
    // how much of the record shows, for when it comes out from under a window
    EnSpring { id: lift; response: 0.22; grain: 0.004 }
    EnSpring { id: warm; response: 0.5; grain: 0.004 }
    readonly property var own: [bx, by, bw, bh, full, dx, dy, ds, lift, warm]

    // sign: the one that was pressed, or nothing if it was asked from outside
    function ask(key, sign) {
        if (order.indexOf(key) < 0)
            return;
        const other = sign && sign !== key ? sign : "";
        // the music stays in its corner whoever asks
        if (open && at === key && (via === other || key === "music" || !sign)) {
            close();
            return;
        }
        const from = at, away = full.value > 0.02, stays = open && from === key;
        // asked from outside, its sign may not show
        held = signs[other] || signs[key] || Qt.rect(roomWide - 200, 5, 120, 30);
        via = other;
        at = key;
        open = true;
        // each sign of the network shows its side
        if (key === "net" && sign) {
            if (stays)
                net.show(other === "bluetooth" ? 1 : 0);
            else
                net.tab = other === "bluetooth" ? 1 : 0;
        }
        if (stays) {
            aim();
            return;
        }
        if (!away) {
            const o = origin(key);
            [[bx, o.x], [by, o.y], [bw, o.width], [bh, o.height]].forEach(p => { p[0].to = p[1]; p[0].snap(); });
        } else if (from !== key) {
            leave(sheets[from]);
        }
        come(page, away && from !== key ? 0.14 : 0.07);
        aim();
        keys.forceActiveFocus();
    }
    function turn(by) {
        if (!open)
            return;
        const there = order.filter(key => key === at || key === "music" || signs[key]);
        ask(there[(there.indexOf(at) + by + there.length) % there.length]);
    }
    function close() {
        if (!open)
            return;
        open = false;
        leave(page);
        aim();
    }
    // one part after another, and out the other way round and much faster
    function come(p, late) {
        if (p.lead)
            p.lead(late);
        else
            p.springs.forEach((s, i) => s.send(1, late + i * 0.05, 0.46, bouncy ? 0.8 : 1));
    }
    function leave(p) {
        const n = p.springs.length;
        p.springs.forEach((s, i) => { if (s.to !== 0 || !s.still) s.send(0, (n - 1 - i) * 0.005, 0.13, 1); });
    }

    readonly property bool bouncy: Prefs.s.bounce
    property bool ready: false
    function aim() {
        if (!ready)
            return;
        const to = open ? goal(at) : origin(at);
        // closing, what is inside starts to go a moment before
        const swing = open ? 0.44 : 0.34, stop = open && bouncy ? 0.84 : 1, late = open ? 0 : 0.045;
        [[by, to.y], [bw, to.width], [bh, to.height]].forEach(p => p[0].send(p[1], late, swing, stop));
        // across the screen it goes too fast to pass the end: it would leave the edge
        bx.send(to.x, late, swing, Math.abs(to.x - bx.value) > 300 ? 1 : stop);
        full.send(open ? 1 : 0, late, open ? 0.4 : 0.32, 1);
        const held = open && at === "music", g = goal("music");
        dx.send(held ? g.x + music.nest.x : rest.x, late, 0.46, bouncy ? 0.8 : 1);
        dy.send(held ? g.y + music.nest.y : rest.y, late, 0.46, bouncy ? 0.8 : 1);
        ds.send(held ? disc.face : restSize, late, 0.46, bouncy ? 0.74 : 1);
        lift.to = held ? 1 : 0;
        warm.to = at === "music" ? 1 : 0;
        if (held)
            aloft = true;
        // closed, a sign of the bar may move or grow: there is nothing to see go
        if (!open && !aloft && full.value === 0)
            own.forEach(s => { s.wait = 0; s.snap(); });
        else
            beat.start();
    }
    Component.onCompleted: { ready = true; aim(); pages.forEach(p => { if (p.stirred) p.stirred.connect(() => beat.start()); if (p.done) p.done.connect(() => close()); }); own.forEach(s => { s.wait = 0; s.snap(); }); }

    // The record is on two surfaces: this one while it moves, and the desktop's
    // when it rests. One is up before the other goes, so it never blinks.
    property bool aloft: false
    property bool grounded: true
    onAloftChanged: if (aloft) up.restart()
    Timer { id: up; interval: 40; onTriggered: if (root.aloft) root.grounded = false }
    Timer { id: down; interval: 60; onTriggered: if (root.grounded) root.aloft = false }
    onMovingChanged: if (!moving && aloft && !(open && at === "music")) { up.stop(); grounded = true; down.restart(); }
    onOpenChanged: down.stop()

    FrameAnimation {
        id: beat
        // The time a frame says it took wobbles even when they reach the screen
        // evenly, and moving by it shows. Each step is the usual frame plus a part
        // of what is owed, so it stays on time without the wobble.
        property real pace: 1 / 60
        property real owed: 0
        property real tick: 0
        property bool fresh: true
        onRunningChanged: { fresh = true; owed = 0; }
        onTriggered: {
            const took = fresh ? pace : Math.max(0.002, Math.min(1 / 30, frameTime));
            fresh = false;
            pace += (took - pace) * 0.08;
            owed += took;
            const part = pace + (owed - pace) * 0.2;
            owed -= part;
            const dt = tick = Prefs.calm ? 10 : part / Prefs.k;
            let still = true;
            const step = s => { s.step(dt); if (Prefs.calm) { s.wait = 0; s.snap(); } still = still && s.still; };
            root.own.forEach(step);
            root.pages.forEach(p => { p.springs.forEach(step); (p.loose || []).forEach(step); });
            if (still)
                stop();
        }
    }

    Rectangle {
        id: box
        objectName: "ventana"
        x: bx.value
        y: by.value
        width: Math.max(1, bw.value)
        height: Math.max(1, bh.value)
        visible: full.value > 0
        // from the record it is already whole, hidden behind it; from the bar it fades
        opacity: root.at === "music" && root.via === "" && !root.covered ? 1 : Math.min(1, full.value * 5)
        radius: { const round = Math.min(width, height) / 2; return round + (24 - round) * Math.min(1, full.value * 1.15); }
        color: EnInk.ground
        clip: true
        Rectangle {
            anchors.fill: parent
            radius: parent.radius
            opacity: warm.value
            gradient: Gradient {
                GradientStop { position: 0; color: Qt.alpha(Tune.accent, 0.2) }
                GradientStop { position: 0.62; color: Qt.alpha(Tune.accent, 0) }
            }
        }
        // held by its corner beside the record; the others, by their middle
        MusicPage { id: music; objectName: "música"; live: root.open && root.at === "music"; enabled: live; width: implicitWidth; height: implicitHeight }
        DayPage { id: day; objectName: "día"; live: root.open && root.at === "day"; enabled: live; x: (box.width - width) / 2; y: (box.height - height) / 2; width: implicitWidth; height: implicitHeight }
        NoticesPage { id: notices; objectName: "avisos"; live: root.open && root.at === "notices"; enabled: live; x: (box.width - width) / 2; y: (box.height - height) / 2; width: implicitWidth; height: implicitHeight }
        SystemPage { id: system; objectName: "equipo"; live: root.open && root.at === "system"; enabled: live; x: (box.width - width) / 2; y: (box.height - height) / 2; width: implicitWidth; height: implicitHeight }
        ClaudePage { id: claude; objectName: "claude"; live: root.open && root.at === "claude"; enabled: live; x: (box.width - width) / 2; y: (box.height - height) / 2; width: implicitWidth; height: implicitHeight }
        TsubaPage { id: tsuba; objectName: "tsuba"; live: root.open && root.at === "tsuba"; enabled: live; x: (box.width - width) / 2; y: (box.height - height) / 2; width: implicitWidth; height: implicitHeight }
        NetPage { id: net; objectName: "red"; live: root.open && root.at === "net"; enabled: live; x: (box.width - width) / 2; y: (box.height - height) / 2; width: implicitWidth; height: implicitHeight }
        WallsPage { id: walls; objectName: "página-fondos"; room: root.roomWide; live: root.open && root.at === "walls"; enabled: live; x: (box.width - width) / 2; y: (box.height - height) / 2; width: implicitWidth; height: implicitHeight }
        PowerPage { id: power; objectName: "encendido"; live: root.open && root.at === "power"; enabled: live; x: (box.width - width) / 2; y: (box.height - height) / 2; width: implicitWidth; height: implicitHeight }
    }

    Disc {
        id: disc
        objectName: "disco"
        x: dx.value - face / 2
        y: dy.value - face / 2
        scale: ds.value / face
        shown: root.aloft
        visible: root.aloft
        opacity: root.covered ? lift.value : 1
    }

    Item {
        id: keys
        focus: true
        Keys.enabled: root.open
        Keys.onPressed: event => {
            if (event.key === Qt.Key_Tab || event.key === Qt.Key_Backtab)
                root.turn(event.key === Qt.Key_Backtab || event.modifiers & Qt.ShiftModifier ? -1 : 1);
            else if (event.key === Qt.Key_Escape)
                root.close();
            else if (!root.page.key(event))
                return;
            event.accepted = true;
        }
    }
}
