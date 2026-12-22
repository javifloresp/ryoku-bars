import QtQuick
import shell.services as Ryoku
import Lithic

// Music: the cover as a printed plate, a ruler you can seek whose ticks follow
// the sound, controls and volume.
Column {
    id: root
    readonly property var player: Ryoku.Media.player
    readonly property bool playing: Ryoku.Media.playing === true
    readonly property var sinkAudio: Ryoku.Audio.sink && Ryoku.Audio.sink.audio ? Ryoku.Audio.sink.audio : null
    readonly property real length: player && player.lengthSupported ? Number(player.length) || 0 : 0
    readonly property real position: player ? Number(player.position) || 0 : 0
    readonly property real played: length > 0 ? Math.min(1, position / length) : 0
    spacing: 21

    function fmt(s) {
        s = Math.max(0, Math.floor(Number(s) || 0));
        return Math.floor(s / 60) + ":" + String(s % 60).padStart(2, "0");
    }

    Timer {
        interval: 500
        repeat: true
        triggeredOnStart: true
        running: root.visible && root.playing
        onTriggered: if (root.player) root.player.positionChanged()
    }

    Row {
        width: parent.width
        spacing: 21
        Item {
            width: 112
            height: 112
            Dither {
                anchors.fill: parent
                anchors.margins: 8
                source: root.player ? String(Ryoku.Music.coverFor(root.player) || "") : ""
                developed: coverHover.hovered
            }
            KiMarks { anchors.fill: parent }
            HoverHandler { id: coverHover }
        }
        Column {
            width: parent.width - 133
            anchors.verticalCenter: parent.verticalCenter
            spacing: 6
            Text {
                width: parent.width
                text: root.player ? (root.player.trackTitle || "Sin título") : "Nada sonando"
                color: Lithic.fg
                font.family: Lithic.font.sans
                font.pixelSize: 21
                font.weight: Font.Bold
                wrapMode: Text.Wrap
                maximumLineCount: 2
                elide: Text.ElideRight
                textFormat: Text.PlainText
                renderType: Text.NativeRendering
            }
            Label { width: parent.width; typeRole: "body"; inkRole: "fg2"; text: root.player ? Ryoku.Theme.joinArtists(root.player.trackArtists, root.player.trackArtist) : "" }
            Tag { width: parent.width; text: root.player ? (root.player.identity || "") : "" }
        }
    }

    Column {
        visible: root.length > 0
        width: parent.width
        spacing: 6
        Item {
            id: scrub
            width: parent.width
            height: 34
            readonly property int count: Math.floor(width / 5) + 1
            readonly property bool listening: root.visible && AudioWatch.sounding && !Lithic.reduceMotion
            onListeningChanged: Ryoku.AudioBars.setActive(scrub, listening)
            Component.onDestruction: Ryoku.AudioBars.setActive(scrub, false)
            Connections {
                target: AudioWatch
                function onResumed() { Ryoku.AudioBars.setActive(scrub, scrub.listening); }
            }
            property bool settled: false
            onSettledChanged: if (settled && listening) settled = false
            FrameAnimation {
                running: root.visible && (scrub.listening || !scrub.settled)
                onTriggered: {
                    const src = Ryoku.AudioBars.levels, k = 1 - Math.exp(-frameTime / 0.05);
                    let still = true;
                    for (let i = 0; i < teeth.count; ++i) {
                        const tooth = teeth.itemAt(i);
                        if (!tooth) continue;
                        const at = Math.abs(i / scrub.count - 0.5) * 2 * (src.length * 0.7 - 1);
                        const level = scrub.listening && src.length ? Number(src[Math.max(0, Math.floor(at))]) || 0 : 0;
                        const want = tooth.rest + Math.pow(Math.min(1, level * 1.6), 0.7) * 24;
                        if (Math.abs(want - tooth.tall) > 0.1) { still = false; tooth.tall += (want - tooth.tall) * k; }
                        else tooth.tall = want;
                    }
                    scrub.settled = still && !scrub.listening;
                }
            }
            Repeater {
                id: teeth
                model: scrub.count
                Rectangle {
                    required property int index
                    readonly property real rest: index % 5 ? 4 : 8
                    property real tall: rest
                    x: index * 5
                    y: scrub.height - 3 - tall
                    width: 1
                    height: tall
                    color: index / scrub.count <= root.played ? Lithic.gold : Lithic.fg3
                }
            }
            Rectangle { y: scrub.height - 3; width: parent.width; height: 1; color: Lithic.vein }
            Rectangle { y: scrub.height - 3; width: parent.width * root.played; height: 3; color: Lithic.gold }
            MouseArea {
                anchors.fill: parent
                enabled: root.player !== null && root.player.canSeek
                cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
                function seek(x) { root.player.position = Math.max(0, Math.min(1, x / width)) * root.length; }
                onPressed: mouse => seek(mouse.x)
                onPositionChanged: mouse => { if (pressed) seek(mouse.x); }
            }
        }
        Item {
            width: parent.width
            height: 12
            Label { typeRole: "monoSm"; inkRole: "fg2"; numeric: true; text: root.fmt(root.position) }
            Label { anchors.right: parent.right; typeRole: "monoSm"; inkRole: "fg3"; numeric: true; text: root.fmt(root.length) }
        }
    }

    Row {
        spacing: 8
        anchors.horizontalCenter: parent.horizontalCenter
        IconPlaque { kind: "line"; glyph: "skip_previous"; accessibleName: "Anterior"; enabled: root.player !== null; onClicked: root.player.previous() }
        Plaque { kind: "gold"; glyph: root.playing ? "pause" : "play_arrow"; text: root.playing ? "Pausar" : "Reproducir"; enabled: root.player !== null; onClicked: Ryoku.Media.toggle() }
        IconPlaque { kind: "line"; glyph: "skip_next"; accessibleName: "Siguiente"; enabled: root.player !== null; onClicked: root.player.next() }
    }

    Row {
        width: parent.width
        spacing: 13
        visible: root.sinkAudio !== null
        IconPlaque {
            id: mute
            small: true
            kind: "quiet"
            anchors.verticalCenter: parent.verticalCenter
            glyph: root.sinkAudio && root.sinkAudio.muted ? "volume_off" : "volume_up"
            accessibleName: "Silenciar"
            onClicked: root.sinkAudio.muted = !root.sinkAudio.muted
        }
        Slider {
            id: volume
            anchors.verticalCenter: parent.verticalCenter
            width: parent.width - mute.width - 13 - 13 - 36
            plane: Lithic.ground
            accessibleName: "Volumen"
            onMoved: if (root.sinkAudio) root.sinkAudio.volume = value / 100
            Binding { target: volume; property: "value"; value: root.sinkAudio ? Math.min(100, (Number(root.sinkAudio.volume) || 0) * 100) : 0; when: !volume.pressed; restoreMode: Binding.RestoreNone }
        }
        Label { width: 36; anchors.verticalCenter: parent.verticalCenter; horizontalAlignment: Text.AlignRight; typeRole: "monoSm"; inkRole: "fg2"; numeric: true; text: Math.round(volume.value) + " %" }
    }
}
