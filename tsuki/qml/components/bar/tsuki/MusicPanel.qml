import QtQuick
import QtQuick.Effects
import shell.services as Ryoku
import Lithic

// Music: the cover, a line you can seek, the controls and the volume.
Column {
    id: root
    readonly property var player: Ryoku.Media.player
    readonly property bool playing: Ryoku.Media.playing === true
    readonly property var sinkAudio: Ryoku.Audio.sink && Ryoku.Audio.sink.audio ? Ryoku.Audio.sink.audio : null
    readonly property real length: player && player.lengthSupported ? Number(player.length) || 0 : 0
    readonly property real position: player ? Number(player.position) || 0 : 0
    spacing: 16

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

    // a line that follows the press
    component Pull: Item {
        id: pull
        signal moved(real part)
        property alias part: line.part
        height: 20
        TsLine { id: line; anchors.verticalCenter: parent.verticalCenter; width: parent.width }
        MouseArea {
            anchors.fill: parent
            cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
            function go(x) { pull.moved(Math.max(0, Math.min(1, x / width))); }
            onPressed: mouse => go(mouse.x)
            onPositionChanged: mouse => { if (pressed) go(mouse.x); }
        }
    }

    Row {
        width: parent.width
        spacing: 18
        Item {
            width: 104
            height: 104
            Image {
                id: cover
                anchors.fill: parent
                visible: false
                source: root.player ? String(Ryoku.Music.coverFor(root.player) || "") : ""
                sourceSize: Qt.size(208, 208)
                fillMode: Image.PreserveAspectCrop
                asynchronous: true
            }
            // round, like the hole
            Rectangle { id: disc; anchors.fill: parent; radius: width / 2; visible: false; layer.enabled: true }
            MultiEffect { anchors.fill: parent; visible: cover.status === Image.Ready; source: cover; maskEnabled: true; maskSource: disc; maskThresholdMin: 0.5; maskSpreadAtMin: 1 }
            Rectangle { anchors.fill: parent; radius: width / 2; visible: cover.status !== Image.Ready; color: TsInk.field; Glyph { anchors.centerIn: parent; name: "music_note"; size: 34; ink: TsInk.fg3 } }
        }
        Column {
            width: parent.width - 122
            anchors.verticalCenter: parent.verticalCenter
            spacing: 5
            TsText { width: parent.width; font.pixelSize: 19; wrapMode: Text.Wrap; maximumLineCount: 2; text: root.player ? root.player.trackTitle || "Sin título" : "Nada sonando" }
            TsText { width: parent.width; quiet: true; text: root.player ? Ryoku.Theme.joinArtists(root.player.trackArtists, root.player.trackArtist) : "" }
            TsTag { width: parent.width; text: root.player ? root.player.identity || "" : "" }
        }
    }
    Column {
        visible: root.length > 0
        width: parent.width
        Pull {
            width: parent.width
            part: root.length > 0 ? root.position / root.length : 0
            enabled: root.player !== null && root.player.canSeek
            onMoved: part => root.player.position = part * root.length
        }
        Item {
            width: parent.width
            height: 14
            TsText { quiet: true; font.pixelSize: 11; text: root.fmt(root.position) }
            TsText { quiet: true; anchors.right: parent.right; font.pixelSize: 11; text: root.fmt(root.length) }
        }
    }
    Row {
        anchors.horizontalCenter: parent.horizontalCenter
        spacing: 14
        TsRound { icon: "skip_previous"; enabled: root.player !== null; onClicked: root.player.previous() }
        TsRound { icon: root.playing ? "pause" : "play_arrow"; main: true; enabled: root.player !== null; onClicked: Ryoku.Media.toggle() }
        TsRound { icon: "skip_next"; enabled: root.player !== null; onClicked: root.player.next() }
    }
    Row {
        visible: root.sinkAudio !== null
        width: parent.width
        spacing: 12
        Glyph {
            id: mute
            anchors.verticalCenter: parent.verticalCenter
            size: 19
            ink: TsInk.fg2
            name: root.sinkAudio && root.sinkAudio.muted ? "volume_off" : "volume_up"
            HoverHandler { cursorShape: Qt.PointingHandCursor }
            TapHandler { onTapped: root.sinkAudio.muted = !root.sinkAudio.muted }
        }
        Pull {
            anchors.verticalCenter: parent.verticalCenter
            width: parent.width - mute.width - 24 - 40
            part: root.sinkAudio && !root.sinkAudio.muted ? Number(root.sinkAudio.volume) || 0 : 0
            onMoved: part => { if (root.sinkAudio) root.sinkAudio.volume = part; }
        }
        TsText { anchors.verticalCenter: parent.verticalCenter; width: 40; horizontalAlignment: Text.AlignRight; quiet: true; font.pixelSize: 12; text: root.sinkAudio ? Math.round(root.sinkAudio.volume * 100) + " %" : "" }
    }
}
