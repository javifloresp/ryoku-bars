import QtQuick
import Quickshell
import Quickshell.Widgets
import shell.services as Ryoku
import Lithic

// The pill in the middle and the window it becomes. The surface that carries it
// always has room for the widest section, so only what is drawn inside moves.
//
// Everything that moves is a spring stepped by one clock. What the edge, the
// corners and the fades do comes from how tall the island is at that moment, so
// they cannot fall out of step with it.
Item {
    id: root
    property string screenName: ""
    property real roomWide: 2560
    property real roomTall: 1440

    readonly property var sections: [
        { key: "home", name: "Inicio", icon: "home", page: homePage },
        { key: "music", name: "Música", icon: "music_note", page: musicPage },
        { key: "tsuba", name: "Tsuba", icon: "terminal", page: tsubaPage },
        { key: "claude", name: "Claude", icon: "auto_awesome", page: claudePage },
        { key: "system", name: "Sistema", icon: "monitoring", page: systemPage },
        { key: "notices", name: "Avisos", icon: "notifications", page: noticesPage },
        { key: "net", name: "Red", icon: "wifi", page: netPage },
        { key: "center", name: "Centro de control", icon: "tune", page: centerPage }]
    // each page says how large it is; live is that it shows, calm that nothing moves either
    Component { id: homePage; HomePage {} }
    Component { id: musicPage; MusicPage {} }
    Component { id: tsubaPage; TsubaPage { onDone: root.close() } }
    Component { id: claudePage; ClaudePage {} }
    Component { id: systemPage; SystemPage {} }
    Component { id: noticesPage; NoticesPage { onLeave: then => root.leave(then) } }
    Component { id: netPage; NetPage { onLeave: then => root.leave(then) } }
    Component { id: centerPage; CenterPage { screenName: root.screenName; onLeave: then => root.leave(then) } }
    readonly property real side: 20
    readonly property real headTall: 58
    readonly property real footTall: 44
    readonly property real flare: 20
    readonly property real most: Math.min(root.roomWide - flare * 2, 900)
    readonly property real tallest: Math.min(root.roomTall - headTall - footTall - 60, 500)
    // the surface: the largest a section can be, and what a spring goes past it
    readonly property real needWide: Math.min(root.roomWide, most + flare * 2 + 40)
    readonly property real needTall: tallest + headTall + footTall + 30
    width: needWide
    height: needTall

    property bool open: false
    property int at: 0
    readonly property string section: open ? sections[at].key : ""
    readonly property alias moving: beat.running
    // for the test: the last step and what it moved
    readonly property alias tick: beat.tick
    readonly property var edges: [wide, tall]

    readonly property Item page: pages.count > at ? pages.itemAt(at) : null
    // where it is going, even: a middle on half a pixel looks soft
    readonly property real restWide: Math.ceil((face.implicitWidth + 28) / 2) * 2
    readonly property real restTall: Prefs.s.pillHeight
    readonly property real goalWide: open ? (page ? page.wide : 600) : restWide
    readonly property real goalTall: open ? (page ? page.tall : 300) + headTall + footTall : restTall
    // the part that hears the pointer. It is where the island will be, not where
    // it is, so the surface tells it once and not on each frame.
    readonly property rect reach: Qt.rect((width - goalWide) / 2, open ? 0 : Prefs.s.gap, goalWide, goalTall)

    onGoalWideChanged: aim()
    onGoalTallChanged: aim()

    function ask(key) {
        const i = root.sections.findIndex(s => s.key === key);
        if (i < 0)
            return;
        if (root.open && root.at === i)
            root.close();
        else
            root.go(i, i > root.at ? 1 : -1);
    }
    function turn(way) {
        const n = root.sections.length;
        if (root.open)
            root.go((root.at + way + n) % n, way);
    }
    function go(i, way) {
        const next = pages.itemAt(i), last = pages.itemAt(root.at);
        if (!root.open && root.over === 0) {
            // from the pill there is nothing to slide from
            for (let n = 0; n < pages.count; n++) {
                const p = pages.itemAt(n);
                p.show.to = p.lit.to = n === i ? 1 : 0;
                p.slot.to = 0;
                for (const s of p.springs) s.snap();
            }
        } else if (i !== root.at) {
            // the one that comes is stuck to the one that leaves, at its same speed
            if (next.show.value < 0.02) {
                next.slot.value = last.slot.value + way;
                next.slot.speed = last.slot.speed;
            }
            next.slot.to = 0;
            last.slot.to = -way;
            next.show.to = next.lit.to = 1;
            last.show.to = last.lit.to = 0;
        }
        root.at = i;
        root.open = true;
        keys.forceActiveFocus();
        root.aim();
    }
    function close() {
        root.open = false;
        root.aim();
    }
    // closes, and does it once the island is a pill again: a capture does not
    // catch it halfway, and what opens gets the keyboard
    property var after: null
    function leave(then) {
        root.after = then;
        root.close();
    }
    onMovingChanged: {
        if (root.moving || !root.after)
            return;
        const then = root.after;
        root.after = null;
        if (!root.open)
            then();
    }

    AwSpring { id: wide; response: root.open ? 0.44 : 0.36; damping: root.open && Prefs.s.bounce ? 0.82 : 1 }
    AwSpring { id: tall; response: root.open ? 0.48 : 0.36; damping: root.open && Prefs.s.bounce ? 0.82 : 1 }

    function aim() {
        if (!root.ready)
            return;
        wide.to = root.goalWide;
        tall.to = root.goalTall;
        beat.start();
    }
    property bool ready: false
    Component.onCompleted: {
        wide.to = root.goalWide;
        tall.to = root.goalTall;
        wide.snap();
        tall.snap();
        root.ready = true;
    }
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
            // a frame that came late slows the movement down for a moment; it does not skip
            const took = fresh ? pace : Math.max(0.002, Math.min(1 / 30, frameTime));
            fresh = false;
            pace += (took - pace) * 0.08;
            owed += took;
            const part = pace + (owed - pace) * 0.2;
            owed -= part;
            const dt = tick = Prefs.calm ? 10 : part / Prefs.k;
            let still = true;
            const step = s => { s.step(dt); still = still && s.still; };
            step(wide);
            step(tall);
            for (let i = 0; i < pages.count; i++)
                pages.itemAt(i).springs.forEach(step);
            if (still)
                stop();
        }
    }

    // Letters, icons and curves cost the most the first time they are drawn. They
    // are all drawn once, too faint to be seen, soon after the bar comes up, so
    // that the first time it opens is like the others.
    property bool warming: false
    Timer { interval: 900; running: true; onTriggered: { root.warming = !root.open; cooled.start(); } }
    Timer { id: cooled; interval: 500; onTriggered: root.warming = false }

    // how far it is from being the pill, in pixels, and what follows from it
    readonly property real over: Math.max(0, tall.value - restTall)
    function part(from, to) { return Math.max(0, Math.min(1, (over - from) / (to - from))); }
    readonly property real join: part(0, 60)
    readonly property real inside: part(50, 200)

    // drawn once and scaled from the corner they share with the edge of the screen
    readonly property real spread: part(30, 120)
    AwCorner { r: root.flare; x: box.x; visible: root.spread > 0; transform: Scale { xScale: -root.spread; yScale: root.spread } }
    AwCorner { r: root.flare; x: box.x + box.width; visible: root.spread > 0; transform: Scale { xScale: root.spread; yScale: root.spread } }

    Rectangle {
        id: box
        objectName: "isla"
        x: (root.width - width) / 2
        y: Prefs.s.gap * (1 - root.join)
        width: wide.value
        height: tall.value
        color: AwInk.ground
        topLeftRadius: root.restTall / 2 * (1 - root.join)
        topRightRadius: topLeftRadius
        bottomLeftRadius: root.restTall / 2 + (26 - root.restTall / 2) * root.join
        bottomRightRadius: bottomLeftRadius
        clip: true

        // the pill
        Row {
            id: face
            objectName: "cara"
            x: (box.width - width) / 2
            height: root.restTall
            spacing: 10
            opacity: 1 - root.part(10, 110)
            visible: opacity > 0
            AwText { anchors.verticalCenter: parent.verticalCenter; font.pixelSize: 20; font.weight: Font.Bold; font.features: { "tnum": 1 }; text: { const h = clock.date.getHours(); return String(Prefs.s.clock24 ? h : h % 12 || 12) + ":" + String(clock.date.getMinutes()).padStart(2, "0"); } }
            Rectangle {
                anchors.verticalCenter: parent.verticalCenter
                width: day.implicitWidth + 18
                height: 24
                radius: 12
                color: AwInk.field
                AwText { id: day; anchors.centerIn: parent; font.pixelSize: 12; font.weight: Font.DemiBold; color: AwInk.fg2; text: clock.date.toLocaleDateString(Qt.locale("es_MX"), "ddd d MMM").replace(/\./g, "") }
            }
            ClippingRectangle {
                anchors.verticalCenter: parent.verticalCenter
                visible: song.visible
                width: 26
                height: 26
                radius: 8
                color: AwInk.field
                opacity: Ryoku.Media.playing ? 1 : 0.5
                Glyph { visible: art.status !== Image.Ready; anchors.centerIn: parent; name: "music_note"; size: 16; filled: true; ink: AwInk.sel }
                Image { id: art; anchors.fill: parent; source: Ryoku.Media.player ? String(Ryoku.Music.coverFor(Ryoku.Media.player) || "") : ""; sourceSize: Qt.size(64, 64); fillMode: Image.PreserveAspectCrop; asynchronous: true }
            }
            AwText { id: song; anchors.verticalCenter: parent.verticalCenter; visible: Prefs.s.showMusic && Ryoku.Media.present; width: Math.min(200, implicitWidth); color: Ryoku.Media.playing ? AwInk.fg2 : AwInk.fg3; text: Ryoku.Media.player ? String(Ryoku.Media.player.trackTitle || "") : "" }
        }
        SystemClock { id: clock; precision: SystemClock.Minutes }
        HoverHandler { enabled: !root.open; cursorShape: Qt.PointingHandCursor }
        TapHandler { enabled: !root.open; gesturePolicy: TapHandler.ReleaseWithinBounds; onTapped: root.go(0, 1) }

        // the window. Its things hang from the middle of the island, which does
        // not move, so the ones that stay are not dragged by the edges.
        Item {
            id: window
            anchors.fill: parent
            enabled: root.open
            opacity: root.warming ? Math.max(1 / 255, root.inside) : root.inside

            Row {
                id: tabs
                x: (box.width - width) / 2
                y: 14
                spacing: 4
                Repeater {
                    model: root.sections.length
                    Item {
                        id: tab
                        required property int index
                        readonly property var info: root.sections[index]
                        readonly property Item page: pages.count > index ? pages.itemAt(index) : null
                        readonly property real lit: page ? page.lit.value : 0
                        objectName: "pestaña-" + info.key
                        width: 34 + (name.implicitWidth + 10) * lit
                        height: 32
                        clip: true
                        Rectangle { anchors.fill: parent; radius: 16; color: AwInk.field; opacity: hover.hovered ? 1 : 0; Behavior on opacity { NumberAnimation { duration: Prefs.ms(130) } } }
                        Rectangle { anchors.fill: parent; radius: 16; color: AwInk.lift; opacity: tab.lit }
                        Glyph { x: 8; anchors.verticalCenter: parent.verticalCenter; name: tab.info.icon; size: 18; filled: true; ink: tab.lit > 0.5 ? AwInk.sel : AwInk.fg3 }
                        AwText { id: name; x: 32; anchors.verticalCenter: parent.verticalCenter; font.weight: Font.DemiBold; elide: Text.ElideNone; opacity: tab.lit; text: tab.info.name }
                        HoverHandler { id: hover; cursorShape: Qt.PointingHandCursor }
                        TapHandler { gesturePolicy: TapHandler.ReleaseWithinBounds; onTapped: if (tab.index !== root.at) root.go(tab.index, tab.index > root.at ? 1 : -1) }
                    }
                }
            }

            // short of the edges: a section wider or taller than the island at that
            // moment would square its corners
            Item {
                id: view
                x: 12
                width: box.width - 24
                height: Math.max(0, box.height - root.footTall)
                clip: true
                // one point moves with the edges and all the pages hang from it: the
                // ones that do not show stay where they are
                Item {
                    x: view.width / 2
                    Repeater {
                        id: pages
                        model: root.sections.length
                        Item {
                            id: page
                            required property int index
                            readonly property var info: root.sections[index]
                            // its place in the strip: 0 is in view, 1 is one island to the right
                            readonly property AwSpring slot: AwSpring { response: 0.46; damping: 0.94; grain: 0.0005 }
                            readonly property AwSpring show: AwSpring { response: 0.34; grain: 0.004 }
                            readonly property AwSpring lit: AwSpring { response: 0.4; grain: 0.004 }
                            readonly property var springs: [slot, show, lit]
                            objectName: "sección-" + info.key
                            readonly property real wide: Math.min(root.most, (body.item ? body.item.implicitWidth : 560) + root.side * 2)
                            readonly property real tall: Math.ceil(Math.min(root.tallest, body.item ? body.item.implicitHeight : 300) / 2) * 2
                            readonly property bool live: root.open && root.at === index
                            x: slot.value * root.most - width / 2
                            y: root.headTall
                            width: wide - root.side * 2
                            height: tall
                            // they stay made and laid out, so the first time does not cost a frame
                            opacity: root.warming ? 1 : show.value
                            enabled: root.at === index
                            readonly property alias item: body.item
                            Loader { id: body; anchors.fill: parent; sourceComponent: page.info.page }
                            Binding { target: body.item; property: "live"; value: page.live; when: body.status === Loader.Ready }
                            Binding { target: body.item; property: "calm"; value: root.warming || page.live && !root.moving; when: body.status === Loader.Ready }
                        }
                    }
                }
            }

            // the keys that work in the section
            Item {
                x: box.width / 2
                y: box.height - 12
                Repeater {
                    model: root.sections.length
                    Row {
                        id: foot
                        required property int index
                        readonly property Item page: pages.count > index ? pages.itemAt(index) : null
                        x: -width / 2
                        y: -height
                        spacing: 18
                        // the last ones are gone before the next ones come
                        opacity: root.warming ? 1 : page ? Math.max(0, page.show.value * 2 - 1) : 0
                        visible: opacity > 0
                        Repeater {
                            model: (foot.page && foot.page.item && foot.page.item.hints || []).concat([["Tab", "Siguiente"], ["Mayús Tab", "Anterior"], ["Esc", "Cerrar"]])
                            Row {
                                id: hint
                                required property var modelData
                                spacing: 7
                                Rectangle {
                                    width: cap.implicitWidth + 12
                                    height: 20
                                    radius: 6
                                    color: AwInk.field
                                    AwText { id: cap; anchors.centerIn: parent; font.pixelSize: 11; font.weight: Font.DemiBold; color: AwInk.fg2; text: hint.modelData[0] }
                                }
                                AwText { anchors.verticalCenter: parent.verticalCenter; font.pixelSize: 12; quiet: true; text: hint.modelData[1] }
                            }
                        }
                    }
                }
            }
        }
    }

    Item {
        id: keys
        focus: true
        Keys.enabled: root.open
        Keys.onPressed: event => {
            // with Shift some keyboards send a key of its own and others the same Tab
            if (event.key === Qt.Key_Backtab || event.key === Qt.Key_Tab)
                root.turn(event.key === Qt.Key_Backtab || event.modifiers & Qt.ShiftModifier ? -1 : 1);
            else if (event.key === Qt.Key_Escape)
                root.close();
            else if (!(root.page && root.page.item && root.page.item.key && root.page.item.key(event)))
                return;
            event.accepted = true;
        }
    }
}
