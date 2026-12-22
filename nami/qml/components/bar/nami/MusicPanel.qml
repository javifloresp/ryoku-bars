import QtQuick
import Quickshell
import shell.services as Ryoku

// Music: cover, track, artist, progress you can seek, controls and volume.
Item {
    id: root
    readonly property var player: Ryoku.Media.player
    readonly property bool playing: Ryoku.Media.playing === true
    readonly property var sinkAudio: Ryoku.Audio.sink && Ryoku.Audio.sink.audio
        ? Ryoku.Audio.sink.audio : null

    implicitWidth: 380
    implicitHeight: col.implicitHeight

    function fmt(s) {
        s = Math.max(0, Math.floor(Number(s) || 0));
        return Math.floor(s / 60) + ":" + String(s % 60).padStart(2, "0");
    }

    // position only updates when asked; tick it while open and playing
    FrameAnimation {
        running: root.visible && root.playing && root.player !== null
        onTriggered: if (root.player) root.player.positionChanged()
    }

    Column {
        id: col
        width: parent.width
        spacing: 14

        Row {
            width: parent.width
            spacing: 14

            Rectangle {
                width: 84
                height: 84
                radius: 14
                color: Prefs.card
                clip: true
                Image {
                    anchors.fill: parent
                    source: root.player ? Ryoku.Music.coverFor(root.player) : ""
                    fillMode: Image.PreserveAspectCrop
                    sourceSize: Qt.size(256, 256)
                    asynchronous: true
                    opacity: status === Image.Ready ? 1 : 0
                    Behavior on opacity { NumberAnimation { duration: Motion.effectsMs } }
                }
                Glyph {
                    anchors.centerIn: parent
                    visible: !root.player
                    text: "music_note"
                    size: 30
                    color: Ryoku.Theme.onSurfaceVariant
                }
            }

            Column {
                width: parent.width - 98
                anchors.verticalCenter: parent.verticalCenter
                spacing: 3
                Text {
                    width: parent.width
                    elide: Text.ElideRight
                    text: root.player ? (root.player.trackTitle || "Sin título") : "Nada sonando"
                    color: Ryoku.Theme.onSurface
                    font.family: Ryoku.Theme.fontPrimary
                    font.pixelSize: 16
                    font.weight: Font.DemiBold
                }
                Text {
                    width: parent.width
                    elide: Text.ElideRight
                    text: root.player ? Ryoku.Theme.joinArtists(root.player.trackArtists, root.player.trackArtist) : ""
                    color: Ryoku.Theme.onSurfaceVariant
                    font.family: Ryoku.Theme.fontPrimary
                    font.pixelSize: 13
                }
                Text {
                    width: parent.width
                    elide: Text.ElideRight
                    text: root.player ? (root.player.identity || "") : ""
                    color: Ryoku.Theme.outline
                    font.family: Ryoku.Theme.fontPrimary
                    font.pixelSize: 11
                }
            }
        }

        // progress
        Item {
            width: parent.width
            height: 28
            visible: root.player !== null && root.player.lengthSupported
            readonly property real len: root.player ? Number(root.player.length) || 0 : 0
            readonly property real pos: root.player ? Number(root.player.position) || 0 : 0

            Rectangle {
                id: bar
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.top: parent.top
                height: 6
                radius: 3
                color: Prefs.card
                Rectangle {
                    height: parent.height
                    radius: 3
                    width: parent.width * (parent.parent.len > 0 ? Math.min(1, parent.parent.pos / parent.parent.len) : 0)
                    color: Ryoku.Theme.primary
                }
                TapHandler {
                    enabled: root.player !== null && root.player.canSeek
                    onTapped: point => root.player.position = (point.position.x / bar.width) * bar.parent.len
                }
                HoverHandler { cursorShape: Qt.PointingHandCursor }
            }
            Text {
                anchors.left: parent.left
                anchors.bottom: parent.bottom
                text: root.fmt(parent.pos)
                color: Ryoku.Theme.onSurfaceVariant
                font.family: Ryoku.Theme.fontPrimary
                font.pixelSize: 11
                font.features: { "tnum": 1 }
            }
            Text {
                anchors.right: parent.right
                anchors.bottom: parent.bottom
                text: root.fmt(parent.len)
                color: Ryoku.Theme.onSurfaceVariant
                font.family: Ryoku.Theme.fontPrimary
                font.pixelSize: 11
                font.features: { "tnum": 1 }
            }
        }

        // live wave, growing out from the centre
        Bars {
            width: parent.width
            height: 34
            count: 40
            mirror: true
            barWidth: Math.max(2, (parent.width - 39 * 3) / 40)
            spacing: 3
            minHeight: 3
            visible: Prefs.s.panelWave
            running: visible && root.visible && AudioWatch.sounding
            color: Ryoku.Theme.primary
        }

        // controls
        Row {
            anchors.horizontalCenter: parent.horizontalCenter
            spacing: 18
            Repeater {
                model: [
                    { icon: "skip_previous", act: "prev", big: false },
                    { icon: root.playing ? "pause" : "play_arrow", act: "toggle", big: true },
                    { icon: "skip_next", act: "next", big: false }
                ]
                Rectangle {
                    id: cb
                    required property var modelData
                    width: modelData.big ? 56 : 44
                    height: 44
                    radius: modelData.big ? 16 : 22
                    color: modelData.big ? Ryoku.Theme.primary : "transparent"
                    StateLayer {
                        anchors.fill: parent
                        radius: parent.radius
                        hovered: ch.hovered
                        pressed: ct.pressed
                        color: cb.modelData.big ? Ryoku.Theme.onPrimary : Ryoku.Theme.onSurface
                    }
                    Glyph {
                        anchors.centerIn: parent
                        text: cb.modelData.icon
                        size: cb.modelData.big ? 26 : 24
                        filled: true
                        color: cb.modelData.big ? Ryoku.Theme.onPrimary : Ryoku.Theme.onSurface
                    }
                    HoverHandler { id: ch; cursorShape: Qt.PointingHandCursor }
                    TapHandler {
                        id: ct
                        onTapped: {
                            if (!root.player) return;
                            if (cb.modelData.act === "prev") root.player.previous();
                            else if (cb.modelData.act === "next") root.player.next();
                            else Ryoku.Media.toggle();
                        }
                    }
                }
            }
        }

        Slider {
            width: parent.width
            icon: root.sinkAudio && root.sinkAudio.muted ? "volume_off" : "volume_up"
            value: root.sinkAudio ? Math.min(1, Number(root.sinkAudio.volume) || 0) : 0
            onMoved: v => { if (root.sinkAudio) root.sinkAudio.volume = v; }
            onIconClicked: if (root.sinkAudio) root.sinkAudio.muted = !root.sinkAudio.muted
        }
    }
}
