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
    property real roomTall: 1480
    // a full-screen window hides it
    property bool covered: false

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
    // and room below for what comes out from under it
    readonly property real under: 210
    readonly property real needTall: Math.min(root.roomTall, tallest + headTall + footTall + 30 + under)
    width: needWide
    height: needTall

    property bool open: false
    property int at: 0
    readonly property string section: open && !search ? sections[at].key : ""
    // it opened, or is about to, as the launcher
    property bool search: false
    readonly property bool finding: open && search
    // closed, it says by itself what has just arrived or changed. Open, that comes
    // out from under it, so nothing you were doing moves
    readonly property var ids: Notices.mine ? Array.from(Ryoku.Notifs.popupsOn(root.screenName)).map(n => n.id) : []
    property var lastIds: []
    onIdsChanged: if (ids.length > 0) lastIds = ids
    readonly property bool telling: !open && ids.length > 0
    readonly property bool levelling: !open && !telling && Levels.shown
    // two sections have the volume in plain sight
    readonly property string below: open && ids.length > 0 ? "notice" : Levels.shown && (telling || open && section !== "music" && section !== "center") ? "level" : ""
    property string lastBelow: ""
    onBelowChanged: { if (below !== "") lastBelow = below; aim(); }
    onTellingChanged: aim()
    onLevellingChanged: aim()
    onFindingChanged: if (!finding) AwFind.left(root.screenName)
    // over a full-screen window too, until it is a quiet pill again
    readonly property bool calling: finding || ids.length > 0 || Levels.shown
    property bool raised: false
    onCallingChanged: if (calling) raised = true; else if (!moving) raised = false
    readonly property alias moving: beat.running
    // a pill and nothing else
    readonly property bool quiet: !open && !telling && !levelling && !moving
    // for the test: the last step and what it moved
    readonly property alias tick: beat.tick
    readonly property var edges: [wide, tall]

    readonly property Item page: pages.count > at ? pages.itemAt(at) : null
    // where it is going, even: a middle on half a pixel looks soft
    readonly property real restWide: Math.ceil((face.implicitWidth + 28) / 2) * 2
    readonly property real restTall: Prefs.s.pillHeight
    readonly property real goalWide: finding ? 640 : open ? (page ? page.wide : 600) : telling ? 480 : levelling ? 300 : restWide
    readonly property real goalTall: finding ? Math.min(tallest + headTall, Math.ceil(finder.implicitHeight / 2) * 2 + 36)
        : open ? (page ? page.tall : 300) + headTall + footTall
        : telling ? Math.min(tallest, Math.ceil(news.implicitHeight / 2) * 2 + 6) : restTall
    readonly property real belowTall: lastBelow === "level" ? 44 : Math.min(under - 20, lone.implicitHeight + 6)
    // the part that hears the pointer. It is where the island will be, not where
    // it is, so the surface tells it once and not on each frame.
    readonly property rect reach: Qt.rect((width - goalWide) / 2, open || telling ? 0 : Prefs.s.gap, goalWide, goalTall)
    readonly property rect reachBelow: below === "notice" ? Qt.rect((width - 480) / 2, goalTall + 10, 480, belowTall) : Qt.rect(0, 0, 0, 0)

    onGoalWideChanged: aim()
    onGoalTallChanged: aim()

    function ask(key) {
        const i = root.sections.findIndex(s => s.key === key);
        if (i < 0)
            return;
        if (root.open && !root.search && root.at === i)
            root.close();
        else
            root.go(i, i > root.at ? 1 : -1);
    }
    function turn(way) {
        const n = root.sections.length;
        if (root.open && !root.search)
            root.go((root.at + way + n) % n, way);
    }
    function go(i, way) {
        const next = pages.itemAt(i), last = pages.itemAt(root.at);
        if (win.value < 0.02 || root.search) {
            // from the pill or the launcher there is nothing to slide from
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
        root.search = false;
        root.open = true;
        keys.forceActiveFocus();
        root.aim();
    }
    function close() {
        root.open = false;
        keys.forceActiveFocus();
        root.aim();
    }
    // the launcher asks for it through AwFind, where each island signs in
    function find() {
        root.search = true;
        root.open = true;
        finder.start();
        root.aim();
    }
    readonly property string popup: search && (open || moving) ? "find" : ""
    Component.onDestruction: {
        Notices.users -= 1;
        if (AwFind.boards[root.screenName] === root)
            AwFind.sign(root.screenName, null);
    }
    // closes, and does it once the island is a pill again: a capture does not
    // catch it halfway, and what opens gets the keyboard
    property var after: null
    function leave(then) {
        root.after = then;
        root.close();
    }
    onMovingChanged: {
        if (!root.moving && !root.calling)
            root.raised = false;
        if (root.moving || !root.after)
            return;
        const then = root.after;
        root.after = null;
        if (!root.open)
            then();
    }

    readonly property bool growing: open || telling
    AwSpring { id: wide; response: root.growing ? 0.44 : 0.36; damping: root.growing && Prefs.s.bounce ? 0.82 : 1 }
    AwSpring { id: tall; response: root.growing ? 0.48 : 0.36; damping: root.growing && Prefs.s.bounce ? 0.82 : 1 }
    // what shows: the window, the launcher in it, the notices, the level, and what
    // comes out from under it
    AwSpring { id: win; response: 0.3; grain: 0.004 }
    AwSpring { id: seek; response: 0.3; grain: 0.004 }
    AwSpring { id: note; response: 0.3; grain: 0.004 }
    AwSpring { id: gauge; response: 0.26; grain: 0.004 }
    AwSpring { id: drop; response: 0.42; damping: Prefs.s.bounce ? 0.84 : 1; grain: 0.002 }
    readonly property var fades: [win, seek, note, gauge, drop]

    function aim() {
        if (!root.ready)
            return;
        wide.to = root.goalWide;
        tall.to = root.goalTall;
        win.to = root.open ? 1 : 0;
        // closing, it stays what it was until it is gone
        if (root.open)
            seek.to = root.search ? 1 : 0;
        note.to = root.telling ? 1 : 0;
        gauge.to = root.levelling ? 1 : 0;
        drop.to = root.below !== "" ? 1 : 0;
        beat.start();
    }
    property bool ready: false
    Component.onCompleted: {
        Notices.users += 1;
        AwFind.sign(root.screenName, root);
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
            root.fades.forEach(step);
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

    // what comes while it is open hides behind the island until then
    Rectangle {
        id: hung
        objectName: "colgada"
        visible: drop.value > 0
        width: root.lastBelow === "level" ? 300 : 480
        height: root.belowTall
        x: (root.width - width) / 2
        y: box.y + box.height - height + (height + 10) * drop.value
        radius: 22
        color: AwInk.ground
        opacity: Math.min(1, drop.value * 2)
        HoverHandler { enabled: root.lastBelow === "notice"; onHoveredChanged: Notices.held = hovered }
        LevelRow { visible: root.lastBelow === "level"; anchors.fill: parent }
        NoticeRow { id: lone; visible: root.lastBelow === "notice"; width: parent.width; nid: root.lastIds.length > 0 ? root.lastIds[0] : -1 }
    }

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
            opacity: (1 - root.part(10, 110)) * (1 - note.value) * (1 - Math.min(1, gauge.value * 1.6))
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
            Plate {
                id: disc
                anchors.verticalCenter: parent.verticalCenter
                visible: song.visible
                width: 26
                record: false
                cover: Tune.cover
                opacity: Ryoku.Media.playing ? 1 : 0.5
                // its rim goes six pixels in a second: more frames would not show
                Timer { interval: 66; repeat: true; running: disc.visible && root.quiet && !root.covered && Prefs.s.spin && !Prefs.calm && Ryoku.Media.playing; onTriggered: disc.turn = (disc.turn + 0.03) % (Math.PI * 2) }
            }
            AwText { id: song; anchors.verticalCenter: parent.verticalCenter; visible: Prefs.s.showMusic && Ryoku.Media.present; width: Math.min(200, implicitWidth); color: Ryoku.Media.playing ? AwInk.fg2 : AwInk.fg3; text: Ryoku.Media.player ? String(Ryoku.Media.player.trackTitle || "") : "" }
        }
        SystemClock { id: clock; precision: SystemClock.Minutes }
        HoverHandler { enabled: !root.open && !root.telling; cursorShape: Qt.PointingHandCursor }
        TapHandler { enabled: !root.open && !root.telling; gesturePolicy: TapHandler.ReleaseWithinBounds; onTapped: root.go(0, 1) }

        LevelRow { x: (box.width - width) / 2; height: root.restTall; visible: gauge.value > 0; opacity: Math.max(0, gauge.value * 1.6 - 0.6) }

        // what has just arrived, one under the other
        Item {
            objectName: "noticias"
            // over the window: even hidden, its tabs hear where the pointer is
            z: 1
            x: (box.width - width) / 2
            width: 480
            height: box.height
            visible: note.value > 0
            enabled: root.telling
            opacity: note.value
            HoverHandler { onHoveredChanged: Notices.held = hovered }
            Column {
                id: news
                y: 2
                width: parent.width
                move: Transition { NumberAnimation { property: "y"; duration: Prefs.ms(260); easing.type: Easing.OutCubic } }
                Repeater {
                    model: ScriptModel { values: root.lastIds }
                    NoticeRow { required property int modelData; nid: modelData; width: 480 }
                }
            }
        }

        // the launcher
        Finder {
            id: finder
            z: 1
            visible: root.search && (root.open || opacity > 0)
            x: (box.width - width) / 2
            y: 18
            width: 604
            height: implicitHeight
            enabled: root.finding
            // it can be short, so it does not wait for the height of a section
            opacity: root.part(20, 100) * win.value * seek.value
            onLeave: then => { AwFind.dismissed(); root.leave(then); }
        }

        // the window. Its things hang from the middle of the island, which does
        // not move, so the ones that stay are not dragged by the edges.
        Item {
            id: window
            anchors.fill: parent
            enabled: root.open && !root.search
            opacity: root.warming ? 1 / 255 : root.inside * win.value * (1 - seek.value)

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
