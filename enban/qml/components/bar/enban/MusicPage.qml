import QtQuick
import shell.services as Ryoku
import Lithic

// What plays. The record is not here: the stage carries it to the place this
// page keeps for it.
Item {
    id: root
    property bool live: false
    implicitWidth: 470
    implicitHeight: 692
    // where the middle of the record goes
    readonly property point nest: Qt.point(24 + 21 + 84, 24 + 21 + 84)
    // in the order they come
    readonly property var pieces: [name, from, line, buttons, rule, wave, level, tuning, bands, presets]
    readonly property var springs: pieces.map(p => p.spring)
    readonly property real position: Math.floor((Number(Ryoku.Music.elapsed) || 0) * 2) / 2
    readonly property var sink: Ryoku.Audio.sink && Ryoku.Audio.sink.audio ? Ryoku.Audio.sink.audio : null
    onLiveChanged: Ryoku.Music.holdClock(root, live)
    Component.onDestruction: Ryoku.Music.holdClock(root, false)

    function key(event) {
        if (event.key === Qt.Key_Space)
            Ryoku.Media.toggle();
        else if (event.key === Qt.Key_Left && Tune.player)
            Tune.player.previous();
        else if (event.key === Qt.Key_Right && Tune.player)
            Tune.player.next();
        else if ((event.key === Qt.Key_Up || event.key === Qt.Key_Down) && root.sink)
            root.sink.volume = Math.max(0, Math.min(Math.max(1, Number(root.sink.volume)), Number(root.sink.volume) + (event.key === Qt.Key_Up ? 1 : -1) * Ryoku.Audio.volumeStep / 100));
        else
            return false;
        return true;
    }

    readonly property real column: 246
    readonly property real wide: implicitWidth - column - 24

    Piece {
        id: name
        x: root.column
        // the last line stays in place whether the title takes one or two
        y: 92
        width: root.wide
        Column {
            y: -height
            width: parent.width
            spacing: 2
            EnText { width: parent.width; font.pixelSize: 18; font.weight: Font.Bold; wrapMode: Text.Wrap; maximumLineCount: 2; text: Tune.title }
            EnText { width: parent.width; font.weight: Font.DemiBold; color: Tune.accent; text: Tune.artist || "Pon algo y aparece aquí" }
        }
    }
    Piece {
        id: from
        x: root.column
        y: 98
        width: root.wide
        height: 24
        Row {
            spacing: 6
            Glyph { anchors.verticalCenter: parent.verticalCenter; name: Tune.playing ? "graphic_eq" : "pause"; size: 16; ink: EnInk.fg2 }
            EnTag { width: Math.min(implicitWidth, root.wide - 22); anchors.verticalCenter: parent.verticalCenter; color: EnInk.fg2; text: Tune.player ? (Tune.playing ? "Suena en " : "En pausa en ") + (Tune.player.identity || "tu equipo") : "Sin reproductor" }
        }
    }
    Piece {
        id: line
        x: root.column
        y: 126
        width: root.wide
        EnPull {
            width: parent.width
            ink: Tune.accent
            part: Tune.length > 0 ? root.position / Tune.length : 0
            enabled: Tune.player !== null && Tune.player.canSeek === true && Tune.length > 0
            onMoved: part => Ryoku.Music.seek(part * Tune.length)
        }
        EnTag { y: 20; font.features: { "tnum": 1 }; text: Ryoku.Music.stamp(root.position) }
        EnTag { y: 20; anchors.right: parent.right; font.features: { "tnum": 1 }; text: Tune.length > 0 ? Ryoku.Music.stamp(Tune.length) : "En vivo" }
    }
    Piece {
        id: buttons
        x: root.column
        y: 174
        width: root.wide
        Row {
            spacing: 6
            EnRound { width: 44; height: 44; enabled: Tune.player !== null; icon: "skip_previous"; onClicked: Tune.player.previous() }
            EnRound { objectName: "pausa"; width: 76; height: 44; main: true; tone: Tune.accent; enabled: Tune.player !== null; icon: Tune.playing ? "pause" : "play_arrow"; onClicked: Ryoku.Media.toggle() }
            EnRound { width: 44; height: 44; enabled: Tune.player !== null; icon: "skip_next"; onClicked: Tune.player.next() }
        }
    }
    Piece { id: rule; x: 24; y: 250; width: root.implicitWidth - 48; Rectangle { width: parent.width; height: 1; color: EnInk.lift } }
    Piece {
        id: wave
        x: 24
        y: 266
        width: root.implicitWidth - 48
        height: 72
        // the bars rise one after another, from the middle out
        Repeater {
            model: Tune.rays
            Rectangle {
                required property int index
                readonly property real step: (wave.width + 3) / Tune.rays
                x: index * step
                width: step - 3
                height: 4 + 66 * Tune.heat[index]
                y: (72 - height) / 2 + 18 * Math.abs(index / Tune.rays - 0.5) * 2 * (1 - wave.at)
                radius: width / 2
                color: Tune.length > 0 && index / Tune.rays > root.position / Tune.length ? EnInk.lift : Tune.accent
            }
        }
    }
    Piece {
        id: level
        x: 24
        y: 354
        width: root.implicitWidth - 48
        EnGauge { width: parent.width; height: 46; title: Ryoku.Audio.sink ? Ryoku.Audio.nodeLabel(Ryoku.Audio.sink) || "Volumen" : "Volumen"; tone: Tune.accent; audio: root.sink; on: "volume_up"; off: "volume_off" }
    }
    Piece {
        id: tuning
        x: 24
        y: 420
        width: root.implicitWidth - 48
        height: 24
        EnText { id: heading; anchors.verticalCenter: parent.verticalCenter; font.weight: Font.DemiBold; text: "Ecualizador" }
        EnTag { x: heading.width + 10; anchors.verticalCenter: parent.verticalCenter; color: Ryoku.Equalizer.on ? Tune.accent : EnInk.fg3; text: Ryoku.Equalizer.on ? root.names[Ryoku.Equalizer.preset] || "A tu gusto" : "Apagado" }
        EnSwitch { objectName: "eq-encendido"; anchors.right: parent.right; tone: Tune.accent; on: Ryoku.Equalizer.on === true; onToggled: Ryoku.Equalizer.setOn(!on) }
    }
    Piece {
        id: bands
        x: 24
        y: 462
        width: root.implicitWidth - 48
        height: 130
        EnTuner { id: tuner; objectName: "eq"; width: parent.width; live: root.live; at: bands.at }
    }
    readonly property var names: ({ Flat: "Plano", Bass: "Graves", Treble: "Agudos", Vocal: "Voz", Pop: "Pop", Rock: "Rock", Jazz: "Jazz", Classic: "Clásica" })
    Piece {
        id: presets
        x: 24
        y: 606
        width: root.implicitWidth - 48
        height: 62
        Repeater {
            model: Ryoku.Equalizer.presets
            Rectangle {
                id: preset
                required property int index
                required property string modelData
                readonly property bool mine: Ryoku.Equalizer.preset === modelData
                objectName: "ajuste-" + modelData
                x: index % 4 * (width + 6)
                y: Math.floor(index / 4) * 34
                width: (presets.width - 18) / 4
                height: 28
                radius: 10
                color: mine ? Ryoku.Equalizer.on ? Tune.accent : EnInk.lift : over.hovered ? EnInk.lift : EnInk.field
                Behavior on color { ColorAnimation { duration: Prefs.ms(140) } }
                EnText { anchors.centerIn: parent; font.pixelSize: 12; font.weight: preset.mine ? Font.DemiBold : Font.Normal; color: preset.mine && Ryoku.Equalizer.on ? EnInk.inkOnSel : preset.mine || over.hovered ? EnInk.fg : EnInk.fg2; text: root.names[preset.modelData] || preset.modelData; Behavior on color { ColorAnimation { duration: Prefs.ms(140) } } }
                HoverHandler { id: over; cursorShape: Qt.PointingHandCursor }
                TapHandler { gesturePolicy: TapHandler.ReleaseWithinBounds; onTapped: tuner.choose(preset.modelData) }
            }
        }
    }
}
