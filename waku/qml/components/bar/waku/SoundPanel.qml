import QtQuick
import shell.services as Ryoku
import Lithic

// Sound: the volume, where it comes out and the microphone.
Column {
    id: root
    spacing: 14
    readonly property var sinkAudio: Ryoku.Audio.sink && Ryoku.Audio.sink.audio ? Ryoku.Audio.sink.audio : null
    readonly property var sourceAudio: Ryoku.Audio.source && Ryoku.Audio.source.audio ? Ryoku.Audio.source.audio : null

    component Measure: Row {
        id: measure
        property var audio: null
        property string on: ""
        property string off: ""
        visible: audio !== null
        width: root.width
        spacing: 12
        Glyph {
            anchors.verticalCenter: parent.verticalCenter
            width: 20
            size: 19
            filled: true
            ink: measure.audio && measure.audio.muted ? WkInk.fg3 : WkInk.fg2
            name: measure.audio && measure.audio.muted ? measure.off : measure.on
            HoverHandler { cursorShape: Qt.PointingHandCursor }
            TapHandler { onTapped: measure.audio.muted = !measure.audio.muted }
        }
        WkPull {
            anchors.verticalCenter: parent.verticalCenter
            width: parent.width - 20 - 24 - 44
            part: measure.audio && !measure.audio.muted ? Number(measure.audio.volume) || 0 : 0
            onMoved: part => { if (measure.audio) measure.audio.volume = part; }
        }
        WkText { anchors.verticalCenter: parent.verticalCenter; width: 44; horizontalAlignment: Text.AlignRight; quiet: true; font.pixelSize: 12; text: measure.audio ? Math.round(measure.audio.volume * 100) + " %" : "" }
    }

    WkHead { title: "Sonido" }
    Measure { audio: root.sinkAudio; on: "volume_up"; off: "volume_off" }
    Measure { audio: root.sourceAudio; on: "mic"; off: "mic_off" }
    // where it is heard: here, in the HomePods or in the television
    Column {
        width: parent.width
        spacing: 8
        visible: Send.here
        WkTag { height: 16; text: "Enviar a" }
        Row {
            spacing: 8
            Repeater {
                model: Send.places
                WkTile {
                    required property var modelData
                    objectName: "enviar-" + modelData.key
                    width: (root.width - 16) / 3
                    icon: modelData.icon
                    title: modelData.name
                    on: Send.at === modelData.key
                    opacity: on && Send.busy ? 0.6 : 1
                    onClicked: Send.to(modelData.key)
                }
            }
        }
        // what the television shows
        Row {
            spacing: 8
            visible: Send.at === "tv" && Send.line === ""
            Repeater {
                model: Send.views
                WkTile {
                    required property var modelData
                    width: (root.width - 16) / 3
                    icon: ({ fondos: "wallpaper", viaje: "blur_on", escritorio: "desktop_windows" })[modelData.key]
                    title: modelData.name
                    on: Send.view === modelData.key
                    onClicked: Send.show(modelData.key)
                }
            }
        }
        WkTag { width: parent.width; visible: text !== ""; wrapMode: Text.Wrap; color: Send.failed ? WkInk.amber : WkInk.fg3; text: Send.line }
    }
    Column {
        width: parent.width
        spacing: 2
        visible: outs.count > 1 && !Send.away
        WkTag { height: 22; text: "Salida" }
        Repeater {
            id: outs
            model: Ryoku.Audio.outputs.filter(n => Ryoku.Audio.alive(n))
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
