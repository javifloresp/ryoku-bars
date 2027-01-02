import QtQuick
import Quickshell
import Quickshell.Services.Mpris
import Quickshell.Widgets
import shell.services as Ryoku
import Lithic

// What plays, in the colours of its cover: the disc with the sound around it, the
// controls, and beside it the words of the song as they are sung, or the volume
// of each program when there are none.
Item {
    id: root
    property bool live: false
    width: 800
    height: 430
    readonly property var player: Ryoku.Media.player
    readonly property string cover: player ? String(Ryoku.Music.coverFor(player) || "") : ""
    readonly property real length: player && player.lengthSupported ? Number(player.length) || 0 : 0
    readonly property real position: Math.floor((Number(Ryoku.Music.elapsed) || 0) * 2) / 2
    readonly property var sinkAudio: Ryoku.Audio.sink && Ryoku.Audio.sink.audio ? Ryoku.Audio.sink.audio : null
    onLiveChanged: Ryoku.Music.holdClock(root, live)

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
        return best ? Qt.hsla(best.hslHue, Math.min(0.85, best.hslSaturation), Math.max(0.68, best.hslLightness), 1) : WkInk.sel;
    }

    readonly property int rays: 60
    property var heat: new Array(rays).fill(0)
    readonly property bool listening: live && Ryoku.Media.playing === true && !Lithic.reduceMotion
    onListeningChanged: Ryoku.AudioBars.setActive(root, listening)
    Component.onDestruction: { Ryoku.AudioBars.setActive(root, false); Ryoku.Music.holdClock(root, false); }
    // quick to rise, slow to fall; it stops once everything is flat
    Timer {
        property bool flat: true
        interval: 33
        repeat: true
        running: root.visible && root.live && (root.listening || !flat)
        onTriggered: {
            const src = Ryoku.AudioBars.levels, n = root.listening ? src.length : 0;
            let peak = 0;
            root.heat = root.heat.map((was, i) => {
                // the same on both halves, the bass below
                const at = Math.abs(i - root.rays / 2) / (root.rays / 2);
                const want = n > 0 ? Math.min(1, (Number(src[Math.floor((1 - at) * (n * 0.7 - 1))]) || 0) * 1.6) : 0;
                const now = was + (want - was) * (want > was ? 0.5 : 0.16);
                peak = Math.max(peak, now);
                return now < 0.004 ? 0 : now;
            });
            flat = peak < 0.004;
        }
    }

    Rectangle {
        width: 510; height: 430; radius: 16
        gradient: Gradient {
            GradientStop { position: 0; color: Qt.tint(WkInk.card, Qt.alpha(root.accent, 0.3)) }
            GradientStop { position: 0.75; color: WkInk.card }
        }
        Item {
            x: 6; y: 6; width: 262; height: 262
            Repeater {
                model: root.rays
                Item {
                    id: ray
                    required property int index
                    anchors.centerIn: parent
                    rotation: index * 360 / root.rays
                    Rectangle { x: -1.5; y: -97 - height; width: 3; height: 4 + 28 * root.heat[ray.index]; radius: 1.5; color: root.accent; antialiasing: true }
                }
            }
            WkDisc { anchors.centerIn: parent; width: 180; height: 180; source: root.cover }
        }
        Column {
            x: 280; width: 212; y: 137 - height / 2; spacing: 6
            Row {
                spacing: 6
                Glyph { anchors.verticalCenter: parent.verticalCenter; name: Ryoku.Media.playing ? "graphic_eq" : "pause"; size: 16; ink: root.accent }
                WkTag { anchors.verticalCenter: parent.verticalCenter; text: !root.player ? "Sin reproductor" : (Ryoku.Media.playing ? "Suena en " : "En pausa en ") + (root.player.identity || "tu equipo") }
            }
            WkText { width: parent.width; font.pixelSize: 21; font.weight: Font.Bold; wrapMode: Text.Wrap; maximumLineCount: 3; text: root.player ? root.player.trackTitle || "Sin título" : "Nada sonando" }
            WkText { width: parent.width; font.weight: Font.DemiBold; color: root.accent; text: root.player ? Ryoku.Theme.joinArtists(root.player.trackArtists, root.player.trackArtist) : "" }
            WkTag { width: parent.width; visible: text !== ""; text: Ryoku.Music.album }
        }
        Item {
            x: 20; y: 278; width: parent.width - 40; height: 36
            visible: root.length > 0
            WkPull { width: parent.width; ink: root.accent; part: root.length > 0 ? root.position / root.length : 0; enabled: root.player !== null && root.player.canSeek; onMoved: part => Ryoku.Music.seek(part * root.length) }
            WkTag { y: 20; font.features: { "tnum": 1 }; text: Ryoku.Music.stamp(root.position) }
            WkTag { y: 20; anchors.right: parent.right; font.features: { "tnum": 1 }; text: Ryoku.Music.stamp(root.length) }
        }
        Row {
            y: 318; anchors.horizontalCenter: parent.horizontalCenter; spacing: 10
            WkRound { visible: root.player !== null && root.player.shuffleSupported === true; icon: "shuffle"; on: root.player !== null && root.player.shuffle === true; tone: root.accent; onClicked: root.player.shuffle = !root.player.shuffle }
            WkRound { icon: "skip_previous"; enabled: root.player !== null; onClicked: root.player.previous() }
            WkRound { width: 76; main: true; tone: root.accent; enabled: root.player !== null; icon: Ryoku.Media.playing ? "pause" : "play_arrow"; onClicked: Ryoku.Media.toggle() }
            WkRound { icon: "skip_next"; enabled: root.player !== null; onClicked: root.player.next() }
            WkRound {
                visible: root.player !== null && root.player.loopSupported === true
                icon: root.player && root.player.loopState === MprisLoopState.Track ? "repeat_one" : "repeat"
                on: root.player !== null && root.player.loopState !== MprisLoopState.None
                tone: root.accent
                onClicked: root.player.loopState = root.player.loopState === MprisLoopState.None ? MprisLoopState.Playlist : root.player.loopState === MprisLoopState.Playlist ? MprisLoopState.Track : MprisLoopState.None
            }
        }
        WkGauge { x: 20; y: 372; width: parent.width - 40; tone: root.accent; title: Ryoku.Audio.sink ? Ryoku.Audio.nodeLabel(Ryoku.Audio.sink) || "Volumen" : "Volumen"; audio: root.sinkAudio; on: "volume_up"; off: "volume_off" }
    }

    WkCard {
        id: side
        x: 520; width: 280; height: 430; radius: 16
        readonly property bool sung: Ryoku.Music.synced === true
        readonly property bool written: !sung && Ryoku.Music.unsynced === true
        Row {
            x: 16; y: 14; spacing: 8
            Glyph { anchors.verticalCenter: parent.verticalCenter; name: side.sung || side.written ? "lyrics" : "tune"; size: 19; ink: root.accent }
            WkText { anchors.verticalCenter: parent.verticalCenter; font.pixelSize: 15; font.weight: Font.DemiBold; text: side.sung || side.written ? "Letra" : "Volumen de cada app" }
        }
        ListView {
            id: song
            x: 16; y: 48; width: parent.width - 32; height: parent.height - 62
            visible: side.sung || side.written
            clip: true
            spacing: 12
            boundsBehavior: Flickable.StopAtBounds
            model: !root.live ? [] : side.sung ? Ryoku.Music.lines : side.written ? Ryoku.Music.plain : []
            // a new model puts the list back at its first line, so it is told again
            function follow() { currentIndex = side.sung ? Ryoku.Music.index : -1; }
            onCountChanged: Qt.callLater(follow)
            Connections { target: Ryoku.Music; function onIndexChanged() { song.follow(); } }
            // the line that is sung stays near the middle
            highlightRangeMode: side.sung && !moving ? ListView.ApplyRange : ListView.NoHighlightRange
            preferredHighlightBegin: height * 0.36
            preferredHighlightEnd: height * 0.36 + 44
            highlightMoveDuration: Prefs.ms(420)
            highlight: Item {}
            delegate: WkText {
                id: verse
                required property var modelData
                required property int index
                readonly property bool now: side.sung && ListView.isCurrentItem
                width: ListView.view.width
                wrapMode: Text.Wrap
                font.pixelSize: 15
                font.weight: Font.DemiBold
                color: now ? root.accent : side.written ? WkInk.fg2 : index < ListView.view.currentIndex ? WkInk.fg3 : WkInk.fg2
                opacity: now || side.written ? 1 : 0.62
                Behavior on opacity { NumberAnimation { duration: Prefs.ms(220) } }
                text: side.sung ? modelData.text || "♪" : String(modelData)
                HoverHandler { enabled: side.sung; cursorShape: Qt.PointingHandCursor }
                TapHandler { enabled: side.sung; onTapped: Ryoku.Music.seek(Number(verse.modelData.t)) }
            }
        }
        Column {
            x: 16; y: 48; width: parent.width - 32
            visible: !side.sung && !side.written
            spacing: 14
            WkTag { width: parent.width; wrapMode: Text.Wrap; text: Ryoku.Music.searching === true ? "Buscando la letra…" : root.player ? "No encontré la letra de esta canción." : "La letra sale aquí cuando pones música." }
            Repeater {
                model: Ryoku.Audio.streams.filter(n => n && n.audio).slice(0, 4)
                Column {
                    id: app
                    required property var modelData
                    width: parent.width
                    spacing: 4
                    Item { width: parent.width; height: 18; WkText { width: parent.width - 50; font.pixelSize: 12; font.weight: Font.DemiBold; text: Ryoku.Audio.streamName(app.modelData) } WkTag { anchors.right: parent.right; text: Math.round(app.modelData.audio.volume * 100) + " %" } }
                    WkPull { width: parent.width; ink: root.accent; part: app.modelData.audio.volume; onMoved: part => app.modelData.audio.volume = part }
                }
            }
            WkText { topPadding: 6; font.weight: Font.DemiBold; text: "Por dónde sale" }
            Column {
                width: parent.width
                spacing: 2
                Repeater {
                    model: Ryoku.Audio.outputs.filter(n => Ryoku.Audio.alive(n)).slice(0, 4)
                    WkRow {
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
