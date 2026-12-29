import QtQuick
import shell.services as Ryoku
import Lithic

// What plays, in the colour of its cover: the cover turns as a record inside a
// bubble that the bass swells, with the wave around it. Then the controls, and
// beside them the words as they are sung, or each program's volume
// and where the sound comes out when there are none.
Item {
    id: root
    property bool live: false
    property bool calm: false
    readonly property var hints: [["Espacio", "Pausa"], ["← →", "Canción"], ["↑ ↓", "Volumen"]]
    implicitWidth: 860
    implicitHeight: 400
    readonly property var player: Ryoku.Media.player
    readonly property bool playing: Ryoku.Media.playing === true
    readonly property real length: player && player.lengthSupported ? Number(player.length) || 0 : 0
    // by halves of a second, so nothing is drawn more often than that
    readonly property real position: Math.floor((Number(Ryoku.Music.elapsed) || 0) * 2) / 2
    readonly property var sink: Ryoku.Audio.sink && Ryoku.Audio.sink.audio ? Ryoku.Audio.sink.audio : null
    onLiveChanged: Ryoku.Music.holdClock(root, live)

    function key(event) {
        if (event.key === Qt.Key_Space)
            Ryoku.Media.toggle();
        else if (event.key === Qt.Key_Left && root.player)
            root.skip(-1);
        else if (event.key === Qt.Key_Right && root.player)
            root.skip(1);
        else if ((event.key === Qt.Key_Up || event.key === Qt.Key_Down) && root.sink)
            root.sink.volume = Math.max(0, Math.min(Math.max(1, Number(root.sink.volume)), Number(root.sink.volume) + (event.key === Qt.Key_Up ? 1 : -1) * Ryoku.Audio.volumeStep / 100));
        else
            return false;
        return true;
    }

    readonly property color accent: Tune.accent
    readonly property bool listening: live && calm && playing && !Prefs.calm
    onListeningChanged: Ryoku.AudioBars.setActive(root, listening)
    Component.onDestruction: { Ryoku.AudioBars.setActive(root, false); Ryoku.Music.holdClock(root, false); }

    // The song that is on the screen. The next one waits for its cover, and then
    // rolls in as the other rolls out, on the side you went.
    readonly property var playingNow: ({
        title: player ? player.trackTitle || "Sin título" : "Nada sonando",
        by: player ? Ryoku.Theme.joinArtists(player.trackArtists, player.trackArtist) : "Pon algo y aparece aquí",
        album: String(Ryoku.Music.album || "")
    })
    property var shown: playingNow
    property int way: 1
    property int front: 0
    property bool due: false
    readonly property var plates: [plateA, plateB]
    readonly property string song: playingNow.title + "\n" + Tune.cover
    onSongChanged: {
        // with a new title and the cover of before, its own may be on the way
        settle.interval = playingNow.title !== shown.title && String(plates[front].cover) === Tune.cover ? 900 : 250;
        settle.restart();
    }
    onPlayingNowChanged: if (shown && playingNow.title === shown.title) shown = playingNow
    Component.onCompleted: plateA.cover = Tune.cover
    // the title and the cover of a song do not come together
    Timer {
        id: settle
        interval: 250
        onTriggered: {
            if (root.playingNow.title === root.shown.title && String(root.plates[root.front].cover) === Tune.cover) {
                root.due = false;
                return;
            }
            root.plates[1 - root.front].cover = Tune.cover;
            root.due = true;
            root.roll();
        }
    }
    function roll() {
        if (!root.due || root.plates[1 - root.front].loading)
            return;
        root.due = false;
        root.front = 1 - root.front;
        root.shown = root.playingNow;
        shift.value = shift.speed = 0;
        if (!root.live || Prefs.calm)
            shift.snap();
        root.rest = false;
    }
    function skip(to) {
        root.way = to;
        forget.restart();
        if (to > 0)
            root.player.next();
        else
            root.player.previous();
    }
    // «back» can start the same song again, and then nothing rolls
    Timer { id: forget; interval: 3000; onTriggered: if (shift.still && !settle.running && !root.due) root.way = 1 }
    AwSpring { id: shift; value: 1; to: 1; response: 0.62; damping: 0.92; grain: 0.002; onStillChanged: if (still) root.way = 1 }
    AwSpring { id: puff; response: 0.3; damping: 0.5; grain: 0.001; to: root.listening ? Tune.bass * 0.07 : 0 }

    // the wave around the bubble: the bass at the foot, the same on both sides,
    // quick to rise and slow to fall. Once all is flat and quiet the clock stops.
    readonly property int bars: 72
    property var heat: new Array(bars).fill(0)
    property real spin: 0
    property real turn: 0
    property bool rest: true
    property real heard: 0
    property bool rising: false
    function step(dt) {
        const near = tau => 1 - Math.exp(-dt / tau), src = Ryoku.AudioBars.levels, n = root.listening ? src.length : 0;
        const full = Math.max(0, Math.min(1, shift.value));
        let peak = 0;
        root.heat = root.heat.map((was, i) => {
            const at = 1 - Math.abs((i + 0.5) / root.bars * 2 - 1);
            const want = n > 0 ? Math.min(1, (Number(src[Math.floor((1 - at) * (n * 0.8 - 1))]) || 0) * 1.3) * full : 0;
            const now = was + (want - was) * near(want > was ? 0.035 : 0.16);
            peak = Math.max(peak, now);
            return now < 0.004 ? 0 : now;
        });
        root.spin += ((root.listening ? Math.PI / 7 : 0) - root.spin) * near(0.5);
        if (!root.listening && root.spin < 0.006)
            root.spin = 0;
        root.turn = (root.turn + root.spin * dt) % (Math.PI * 2);
        shift.step(dt);
        puff.step(dt);

        // a strong beat lets a few bubbles go
        const rise = Tune.bass - root.heard, beat = rise > 0.03 && !root.rising;
        if (Tune.bass !== root.heard)
            root.rising = rise > 0.03;
        root.heard = Tune.bass;
        let free = beat && root.listening ? 2 : 0, afloat = false;
        for (let i = 0; i < bubbles.count; i++) {
            const b = bubbles.itemAt(i);
            if (b.age >= b.life && free > 0) {
                free--;
                b.launch();
            }
            if (b.age < b.life) {
                b.rise(root.listening ? dt : dt * 4, dt);
                afloat = true;
            }
        }
        root.rest = !root.listening && peak < 0.004 && root.spin === 0 && shift.still && puff.still && !afloat;
    }
    FrameAnimation {
        running: root.visible && root.live && (root.listening || !root.rest)
        onTriggered: root.step(Math.max(0.002, Math.min(1 / 30, frameTime)))
    }

    Rectangle {
        width: 540
        height: 400
        radius: 16
        gradient: Gradient {
            GradientStop { position: 0; color: Qt.tint(AwInk.card, Qt.alpha(root.accent, 0.26)) }
            GradientStop { position: 0.7; color: AwInk.card }
        }
        // the bubble, and what goes around it
        Item {
            id: bubble
            x: 140
            y: 148
            readonly property real r: 80
            readonly property real come: Math.max(0, Math.min(1, shift.value))
            Repeater {
                id: bubbles
                model: 8
                Rectangle {
                    id: drop
                    property real age: 1
                    property real life: 1
                    property real size: 0
                    property real speed: 0
                    property real phase: 0
                    readonly property real part: Math.min(1, age / life)
                    function launch() {
                        const a = (Math.random() - 0.5) * 2.5 - Math.PI / 2;
                        size = 6 + Math.random() * 12;
                        speed = 26 + Math.random() * 20;
                        phase = Math.random() * 6;
                        x = Math.cos(a) * 102 - size / 2;
                        y = Math.sin(a) * 102 - size / 2;
                        life = 1.6 + Math.random();
                        age = 0;
                    }
                    function rise(older, dt) {
                        age += older;
                        x += Math.sin(phase + age * 3) * 9 * dt;
                        y -= speed * dt;
                    }
                    visible: age < life
                    width: size
                    height: size
                    radius: size / 2
                    scale: 0.6 + 0.5 * part
                    // gone by the edge of the card
                    opacity: Math.min(1, part * 6) * Math.pow(1 - part, 0.6) * Math.max(0, Math.min(1, (y + 144) / 26))
                    color: Qt.alpha(root.accent, 0.16)
                    border.width: 1.4
                    border.color: Qt.alpha(root.accent, 0.85)
                    Rectangle { x: parent.width * 0.24; y: x; width: parent.width * 0.2; height: width; radius: width / 2; color: "white"; opacity: 0.8 }
                }
            }
            Item {
                scale: 1 + puff.value
                Rectangle { anchors.centerIn: parent; width: 2 * bubble.r + 20 + 400 * Math.max(0, puff.value); height: width; radius: width / 2; opacity: bubble.come; color: Qt.alpha(root.accent, 0.1 + 1.7 * Math.max(0, puff.value)) }
                Repeater {
                    model: root.bars
                    Item {
                        id: ray
                        required property int index
                        rotation: (index + 0.5) * 360 / root.bars
                        opacity: bubble.come
                        Rectangle {
                            x: -2
                            y: -bubble.r - 8 - height
                            width: 4
                            height: 4 + 32 * root.heat[ray.index]
                            radius: 2
                            antialiasing: true
                            // it lights up around as the song goes
                            color: root.length > 0 && ray.index / root.bars > root.position / root.length ? AwInk.lift : root.accent
                        }
                    }
                }
            }
            component Side: Plate {
                required property int index
                readonly property bool front: root.front === index
                // it rolls as far as it moves
                readonly property real off: front ? root.way * 170 * (1 - shift.value) : -root.way * 250 * shift.value
                width: bubble.r * 2
                x: off - bubble.r
                y: -bubble.r
                turn: root.turn + off / bubble.r
                visible: front || shift.value < 0.53
                scale: front ? (0.55 + 0.45 * shift.value) * (1 + puff.value) : 1
                opacity: front ? Math.min(1, bubble.come * 1.6) : Math.max(0, 1 - shift.value * 1.9)
                onLoadingChanged: root.roll()
            }
            Side { id: plateA; index: 0 }
            Side { id: plateB; index: 1 }
        }
        Column {
            // the name waits until the one before is out
            readonly property real come: Math.max(0, Math.min(1, (shift.value - 0.4) / 0.6))
            x: 290 + root.way * 28 * (1 - come)
            width: 232
            y: 148 - height / 2
            opacity: come
            spacing: 6
            Row {
                spacing: 6
                Glyph { anchors.verticalCenter: parent.verticalCenter; name: root.playing ? "graphic_eq" : "pause"; size: 16; ink: root.accent }
                AwTag { anchors.verticalCenter: parent.verticalCenter; color: AwInk.fg2; text: !root.player ? "Sin reproductor" : (root.playing ? "Suena en " : "En pausa en ") + (root.player.identity || "tu equipo") }
            }
            AwText { width: parent.width; font.pixelSize: 23; font.weight: Font.Bold; wrapMode: Text.Wrap; maximumLineCount: 3; text: root.shown.title }
            AwText { width: parent.width; font.pixelSize: 15; font.weight: Font.DemiBold; color: root.accent; text: root.shown.by }
            AwText { width: parent.width; visible: text !== ""; font.pixelSize: 12; color: AwInk.fg2; text: root.shown.album }
        }
        AwPull {
            x: 20
            y: 284
            width: 500
            ink: root.accent
            part: root.length > 0 ? root.position / root.length : 0
            enabled: root.player !== null && root.player.canSeek && root.length > 0
            onMoved: part => Ryoku.Music.seek(part * root.length)
        }
        AwText { x: 20; y: 306; font.pixelSize: 12; color: AwInk.fg2; font.features: { "tnum": 1 }; text: Ryoku.Music.stamp(root.position) }
        AwText { anchors.right: parent.right; anchors.rightMargin: 20; y: 306; font.pixelSize: 12; color: AwInk.fg2; font.features: { "tnum": 1 }; text: root.length > 0 ? Ryoku.Music.stamp(root.length) : "En vivo" }
        Row {
            x: 20
            y: 332
            spacing: 8
            AwRound { height: 48; width: 50; enabled: root.player !== null; icon: "skip_previous"; onClicked: root.skip(-1) }
            AwRound { objectName: "pausa"; height: 48; width: 80; main: true; tone: root.accent; enabled: root.player !== null; icon: root.playing ? "pause" : "play_arrow"; onClicked: Ryoku.Media.toggle() }
            AwRound { height: 48; width: 50; enabled: root.player !== null; icon: "skip_next"; onClicked: root.skip(1) }
        }
        AwGauge { x: 228; y: 332; width: 292; height: 48; title: Ryoku.Audio.sink ? Ryoku.Audio.nodeLabel(Ryoku.Audio.sink) || "Volumen" : "Volumen"; tone: root.accent; audio: root.sink; on: "volume_up"; off: "volume_off" }
    }

    AwCard {
        id: side
        x: 552
        width: 308
        height: 400
        readonly property bool sung: Ryoku.Music.synced === true
        readonly property bool written: !sung && Ryoku.Music.unsynced === true
        AwText { x: 20; y: 16; font.pixelSize: 15; font.weight: Font.DemiBold; text: side.sung || side.written ? "Letra" : "Volumen de cada app" }
        AwTag { anchors.right: parent.right; anchors.rightMargin: 20; y: 19; visible: !side.sung && !side.written; text: Ryoku.Music.searching === true ? "Buscando la letra" : root.player ? "Sin letra" : "" }
        ListView {
            id: song
            objectName: "letra"
            x: 20
            y: 50
            width: parent.width - 40
            height: parent.height - 62
            visible: side.sung || side.written
            clip: true
            spacing: 12
            boundsBehavior: Flickable.StopAtBounds
            model: side.sung ? Ryoku.Music.lines : side.written ? Ryoku.Music.plain : []
            // a new model puts the list back at its first line, so it is told again
            function follow() { currentIndex = side.sung && root.live ? Ryoku.Music.index : -1; }
            onCountChanged: Qt.callLater(follow)
            Connections { target: root; function onLiveChanged() { song.follow(); } }
            Connections { target: Ryoku.Music; function onIndexChanged() { if (root.live) song.follow(); } }
            // the line that is sung stays near the middle
            highlightRangeMode: side.sung && !moving ? ListView.ApplyRange : ListView.NoHighlightRange
            preferredHighlightBegin: height * 0.36
            preferredHighlightEnd: height * 0.36 + 44
            highlightMoveDuration: Prefs.ms(420)
            highlight: Item {}
            delegate: AwText {
                id: verse
                required property var modelData
                required property int index
                readonly property bool now: side.sung && ListView.isCurrentItem
                width: ListView.view.width
                wrapMode: Text.Wrap
                font.pixelSize: 16
                font.weight: Font.DemiBold
                color: now ? root.accent : AwInk.fg2
                opacity: now || side.written ? 1 : index < ListView.view.currentIndex ? 0.45 : 0.72
                Behavior on opacity { enabled: root.calm; NumberAnimation { duration: Prefs.ms(220) } }
                text: side.sung ? modelData.text || "♪" : String(modelData)
                HoverHandler { enabled: side.sung; cursorShape: Qt.PointingHandCursor }
                TapHandler { enabled: side.sung; onTapped: Ryoku.Music.seek(Number(verse.modelData.t)) }
            }
        }
        AwGauge { x: 20; y: 332; width: parent.width - 40; height: 48; title: "Micrófono"; tone: root.accent; audio: !side.sung && !side.written && Ryoku.Audio.source && Ryoku.Audio.source.audio ? Ryoku.Audio.source.audio : null; on: "mic"; off: "mic_off" }
        Column {
            x: 20
            y: 52
            width: parent.width - 40
            visible: !side.sung && !side.written
            spacing: 12
            readonly property var streams: Array.from(Ryoku.Audio.streams || []).filter(n => n && n.audio).slice(0, 3)
            id: apps
            AwTag { visible: apps.streams.length === 0; text: "Ninguna app suena ahora" }
            Repeater {
                model: apps.streams
                Column {
                    id: app
                    required property var modelData
                    width: parent.width
                    spacing: 2
                    Item { width: parent.width; height: 18; AwText { width: parent.width - 50; font.pixelSize: 13; text: Ryoku.Audio.streamName(app.modelData) } AwTag { anchors.right: parent.right; text: Math.round(app.modelData.audio.volume * 100) + " %" } }
                    AwPull { width: parent.width; ink: root.accent; part: app.modelData.audio.volume; onMoved: part => app.modelData.audio.volume = part }
                }
            }
            AwText { topPadding: 6; font.pixelSize: 15; font.weight: Font.DemiBold; text: "Por dónde sale" }
            Column {
                x: -8
                width: parent.width + 16
                spacing: 2
                Repeater {
                    model: Array.from(Ryoku.Audio.outputs || []).filter(n => Ryoku.Audio.alive(n)).slice(0, 2)
                    AwRow {
                        required property var modelData
                        lit: Ryoku.Audio.sink !== null && Ryoku.Audio.sink.name === modelData.name
                        icon: Ryoku.Audio.nodeIcon(modelData)
                        title: Ryoku.Audio.nodeLabel(modelData)
                        onClicked: Ryoku.Audio.setOutput(modelData)
                    }
                }
            }
        }
    }
}
