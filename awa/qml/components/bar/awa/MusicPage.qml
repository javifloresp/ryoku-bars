import QtQuick
import Quickshell
import Quickshell.Widgets
import shell.services as Ryoku
import Lithic

// What plays, in the colour of its cover: a wave that follows the sound, the
// controls, and beside them the words as they are sung, or each program's volume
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
    readonly property string cover: player ? String(Ryoku.Music.coverFor(player) || "") : ""
    readonly property real length: player && player.lengthSupported ? Number(player.length) || 0 : 0
    // by halves of a second, so nothing is drawn more often than that
    readonly property real position: Math.floor((Number(Ryoku.Music.elapsed) || 0) * 2) / 2
    readonly property var sink: Ryoku.Audio.sink && Ryoku.Audio.sink.audio ? Ryoku.Audio.sink.audio : null
    onLiveChanged: Ryoku.Music.holdClock(root, live)

    function key(event) {
        if (event.key === Qt.Key_Space)
            Ryoku.Media.toggle();
        else if (event.key === Qt.Key_Left && root.player)
            root.player.previous();
        else if (event.key === Qt.Key_Right && root.player)
            root.player.next();
        else if ((event.key === Qt.Key_Up || event.key === Qt.Key_Down) && root.sink)
            root.sink.volume = Math.max(0, Math.min(Math.max(1, Number(root.sink.volume)), Number(root.sink.volume) + (event.key === Qt.Key_Up ? 1 : -1) * Ryoku.Audio.volumeStep / 100));
        else
            return false;
        return true;
    }

    // the liveliest colour of the cover, light enough to be read
    ColorQuantizer { id: quant; source: root.cover; depth: 3; rescaleSize: 48 }
    readonly property color accent: {
        let best = null, most = 0.14;
        for (const c of quant.colors) {
            const worth = c.hslSaturation * (1 - Math.abs(c.hslLightness - 0.55));
            if (worth > most) {
                most = worth;
                best = c;
            }
        }
        return best ? Qt.hsla(best.hslHue, Math.min(0.85, best.hslSaturation), Math.max(0.68, best.hslLightness), 1) : AwInk.sel;
    }

    // the wave: quick to rise, slow to fall, and it stops once it is flat
    readonly property int bars: 64
    property var heat: new Array(bars).fill(0)
    readonly property bool listening: live && calm && playing && !Lithic.reduceMotion
    onListeningChanged: Ryoku.AudioBars.setActive(root, listening)
    Component.onDestruction: { Ryoku.AudioBars.setActive(root, false); Ryoku.Music.holdClock(root, false); }
    Timer {
        property bool flat: true
        interval: 33
        repeat: true
        running: root.visible && root.live && (root.listening || !flat)
        onTriggered: {
            const src = Ryoku.AudioBars.levels, n = root.listening ? src.length : 0;
            let peak = 0;
            root.heat = root.heat.map((was, i) => {
                // the bass in the middle, the same on both sides
                const at = Math.abs(i - (root.bars - 1) / 2) / (root.bars / 2);
                const want = n > 0 ? Math.min(1, (Number(src[Math.floor(at * (n * 0.8 - 1))]) || 0) * 1.5) : 0;
                const now = was + (want - was) * (want > was ? 0.5 : 0.16);
                peak = Math.max(peak, now);
                return now < 0.004 ? 0 : now;
            });
            flat = peak < 0.004;
        }
    }

    Rectangle {
        width: 540
        height: 400
        radius: 16
        gradient: Gradient {
            GradientStop { position: 0; color: Qt.tint(AwInk.card, Qt.alpha(root.accent, 0.26)) }
            GradientStop { position: 0.7; color: AwInk.card }
        }
        ClippingRectangle {
            x: 20
            y: 20
            width: 168
            height: 168
            radius: 14
            color: AwInk.field
            Glyph { visible: art.status !== Image.Ready; anchors.centerIn: parent; name: "music_note"; size: 64; filled: true; ink: AwInk.fg3 }
            Image { id: art; anchors.fill: parent; source: root.cover; sourceSize: Qt.size(336, 336); fillMode: Image.PreserveAspectCrop; asynchronous: true }
        }
        Column {
            x: 208
            width: parent.width - 228
            y: 104 - height / 2
            spacing: 6
            Row {
                spacing: 6
                Glyph { anchors.verticalCenter: parent.verticalCenter; name: root.playing ? "graphic_eq" : "pause"; size: 16; ink: root.accent }
                AwTag { anchors.verticalCenter: parent.verticalCenter; color: AwInk.fg2; text: !root.player ? "Sin reproductor" : (root.playing ? "Suena en " : "En pausa en ") + (root.player.identity || "tu equipo") }
            }
            AwText { width: parent.width; font.pixelSize: 24; font.weight: Font.Bold; wrapMode: Text.Wrap; maximumLineCount: 2; text: root.player ? root.player.trackTitle || "Sin título" : "Nada sonando" }
            AwText { width: parent.width; font.pixelSize: 15; font.weight: Font.DemiBold; color: root.accent; text: root.player ? Ryoku.Theme.joinArtists(root.player.trackArtists, root.player.trackArtist) : "Pon algo y aparece aquí" }
            AwText { width: parent.width; visible: text !== ""; font.pixelSize: 12; color: AwInk.fg2; text: Ryoku.Music.album }
        }
        Row {
            id: wave
            x: 20
            y: 202
            height: 64
            spacing: 3
            readonly property real thick: (500 + 3) / root.bars - 3
            Repeater {
                model: root.bars
                Rectangle {
                    required property int index
                    anchors.verticalCenter: parent.verticalCenter
                    width: wave.thick
                    height: 4 + 60 * root.heat[index]
                    radius: width / 2
                    // what was already played is lit
                    color: root.length > 0 && index / root.bars > root.position / root.length ? AwInk.lift : root.accent
                }
            }
        }
        AwPull {
            x: 20
            y: 272
            width: 500
            ink: root.accent
            part: root.length > 0 ? root.position / root.length : 0
            enabled: root.player !== null && root.player.canSeek && root.length > 0
            onMoved: part => Ryoku.Music.seek(part * root.length)
        }
        AwText { x: 20; y: 294; font.pixelSize: 12; color: AwInk.fg2; font.features: { "tnum": 1 }; text: Ryoku.Music.stamp(root.position) }
        AwText { anchors.right: parent.right; anchors.rightMargin: 20; y: 294; font.pixelSize: 12; color: AwInk.fg2; font.features: { "tnum": 1 }; text: root.length > 0 ? Ryoku.Music.stamp(root.length) : "En vivo" }
        Row {
            x: 20
            y: 332
            spacing: 8
            AwRound { height: 48; width: 50; enabled: root.player !== null; icon: "skip_previous"; onClicked: root.player.previous() }
            AwRound { objectName: "pausa"; height: 48; width: 80; main: true; tone: root.accent; enabled: root.player !== null; icon: root.playing ? "pause" : "play_arrow"; onClicked: Ryoku.Media.toggle() }
            AwRound { height: 48; width: 50; enabled: root.player !== null; icon: "skip_next"; onClicked: root.player.next() }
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
