import QtQuick
import shell.services as Ryoku

// Quick settings: the everyday toggles, volume and microphone, and the session
// buttons. Each toggle goes through Ryoku's own Toggles service.
Item {
    id: root
    signal done()

    readonly property var sinkAudio: Ryoku.Audio.sink && Ryoku.Audio.sink.audio
        ? Ryoku.Audio.sink.audio : null
    readonly property var sourceAudio: Ryoku.Audio.source && Ryoku.Audio.source.audio
        ? Ryoku.Audio.source.audio : null

    implicitWidth: 400
    implicitHeight: col.implicitHeight

    Column {
        id: col
        width: parent.width
        spacing: 12

        Row {
            width: parent.width
            spacing: 8
            Text {
                anchors.verticalCenter: parent.verticalCenter
                width: parent.width - power.width - 8
                text: "Ajustes rápidos"
                color: Ryoku.Theme.onSurface
                font.family: Ryoku.Theme.fontPrimary
                font.pixelSize: 16
                font.weight: Font.DemiBold
            }
            Row {
                id: power
                spacing: 4
                Repeater {
                    model: [
                        { id: "lock", icon: "lock" },
                        { id: "suspend", icon: "bedtime" },
                        { id: "reboot", icon: "restart_alt" },
                        { id: "shutdown", icon: "power_settings_new" }
                    ]
                    Item {
                        id: pb
                        required property var modelData
                        width: 34
                        height: 34
                        StateLayer {
                            anchors.fill: parent
                            hovered: ph.hovered
                            pressed: pt.pressed
                        }
                        Glyph {
                            anchors.centerIn: parent
                            text: pb.modelData.icon
                            size: 19
                            color: pb.modelData.id === "shutdown" ? Ryoku.Theme.error : Ryoku.Theme.onSurface
                        }
                        HoverHandler { id: ph; cursorShape: Qt.PointingHandCursor }
                        TapHandler {
                            id: pt
                            onTapped: { root.done(); Ryoku.SessionActions.run(pb.modelData.id); }
                        }
                    }
                }
            }
        }

        Grid {
            width: parent.width
            columns: 2
            columnSpacing: 8
            rowSpacing: 8
            readonly property real cellW: (width - columnSpacing) / 2

            Tile {
                width: parent.cellW
                icon: Ryoku.Toggles.wifiOn ? "wifi" : "wifi_off"
                label: "Wi‑Fi"
                detail: Ryoku.Network.kind === "ethernet" ? "Cable conectado"
                    : Ryoku.Network.activeSsid || (Ryoku.Toggles.wifiOn ? "Sin conexión" : "Apagado")
                on: Ryoku.Toggles.wifiOn
                onClicked: Ryoku.Toggles.toggleWifi()
            }
            Tile {
                width: parent.cellW
                icon: Ryoku.Toggles.btOn ? "bluetooth" : "bluetooth_disabled"
                label: "Bluetooth"
                detail: Ryoku.Toggles.btOn ? "Encendido" : "Apagado"
                on: Ryoku.Toggles.btOn
                onClicked: Ryoku.Toggles.toggleBt()
            }
            Tile {
                width: parent.cellW
                icon: "do_not_disturb_on"
                label: "No molestar"
                detail: Ryoku.Toggles.dnd ? "Activado" : "Desactivado"
                on: Ryoku.Toggles.dnd
                onClicked: Ryoku.Toggles.toggleDnd()
            }
            Tile {
                width: parent.cellW
                icon: "nightlight"
                label: "Luz nocturna"
                detail: Ryoku.Toggles.nightOn ? Ryoku.Nightlight.temperature + " K" : "Apagada"
                on: Ryoku.Toggles.nightOn
                onClicked: Ryoku.Toggles.toggleNight()
            }
            Tile {
                width: parent.cellW
                icon: "coffee"
                label: "Mantener despierto"
                detail: Ryoku.Toggles.keepAwake ? "No se suspende" : "Normal"
                on: Ryoku.Toggles.keepAwake
                onClicked: Ryoku.Toggles.toggleCaffeine()
            }
            Tile {
                width: parent.cellW
                icon: "sports_esports"
                label: "Modo juego"
                detail: Ryoku.Toggles.gameMode ? "Activado" : "Desactivado"
                on: Ryoku.Toggles.gameMode
                onClicked: Ryoku.Toggles.toggleGame()
            }
        }

        Slider {
            width: parent.width
            icon: root.sinkAudio && root.sinkAudio.muted ? "volume_off" : "volume_up"
            value: root.sinkAudio ? Math.min(1, Number(root.sinkAudio.volume) || 0) : 0
            onMoved: v => { if (root.sinkAudio) root.sinkAudio.volume = v; }
            onIconClicked: if (root.sinkAudio) root.sinkAudio.muted = !root.sinkAudio.muted
        }
        // where the sound goes: every output, the current one marked; a
        // Bluetooth speaker shows up here once it is connected
        Column {
            width: parent.width
            spacing: 4
            visible: outs.count > 1
            Text {
                text: "Salida de audio"
                color: Ryoku.Theme.onSurfaceVariant
                font.family: Ryoku.Theme.fontPrimary
                font.pixelSize: 11
                font.weight: Font.DemiBold
                bottomPadding: 2
            }
            Repeater {
                id: outs
                model: Ryoku.Audio.outputs.filter(n => Ryoku.Audio.alive(n))
                Rectangle {
                    id: out
                    required property var modelData
                    readonly property bool current: Ryoku.Audio.sink !== null && Ryoku.Audio.sink.name === modelData.name
                    width: parent.width
                    height: 40
                    radius: 14
                    color: current ? Qt.alpha(Ryoku.Theme.primary, 0.18) : Prefs.card
                    Behavior on color { ColorAnimation { duration: Motion.effectsMs } }
                    StateLayer { anchors.fill: parent; radius: parent.radius; hovered: oh.hovered; pressed: ot.pressed }
                    Row {
                        anchors.left: parent.left
                        anchors.leftMargin: 12
                        anchors.right: parent.right
                        anchors.rightMargin: 12
                        anchors.verticalCenter: parent.verticalCenter
                        spacing: 10
                        Glyph {
                            anchors.verticalCenter: parent.verticalCenter
                            text: Ryoku.Audio.nodeIcon(out.modelData)
                            size: 18
                            filled: out.current
                            color: out.current ? Ryoku.Theme.primary : Ryoku.Theme.onSurfaceVariant
                        }
                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            width: parent.width - 28 - 28
                            elide: Text.ElideRight
                            text: Ryoku.Audio.nodeLabel(out.modelData)
                            color: Ryoku.Theme.onSurface
                            font.family: Ryoku.Theme.fontPrimary
                            font.pixelSize: 13
                            font.weight: out.current ? Font.DemiBold : Font.Normal
                        }
                        Glyph {
                            anchors.verticalCenter: parent.verticalCenter
                            visible: out.current
                            text: "check"
                            size: 18
                            color: Ryoku.Theme.primary
                        }
                    }
                    HoverHandler { id: oh; cursorShape: Qt.PointingHandCursor }
                    TapHandler { id: ot; onTapped: Ryoku.Audio.setOutput(out.modelData) }
                }
            }
        }
        Slider {
            width: parent.width
            icon: Ryoku.Toggles.micMuted ? "mic_off" : "mic"
            value: root.sourceAudio ? Math.min(1, Number(root.sourceAudio.volume) || 0) : 0
            onMoved: v => { if (root.sourceAudio) root.sourceAudio.volume = v; }
            onIconClicked: Ryoku.Toggles.toggleMic()
        }

        Row {
            anchors.right: parent.right
            spacing: 6
            Rectangle {
                width: settingsRow.implicitWidth + 24
                height: 32
                radius: 16
                color: Prefs.card
                StateLayer {
                    anchors.fill: parent
                    hovered: sh.hovered
                    pressed: st.pressed
                }
                Row {
                    id: settingsRow
                    anchors.centerIn: parent
                    spacing: 6
                    Glyph { anchors.verticalCenter: parent.verticalCenter; text: "settings"; size: 16 }
                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        text: "Ryoku Settings"
                        color: Ryoku.Theme.onSurface
                        font.family: Ryoku.Theme.fontPrimary
                        font.pixelSize: 12
                    }
                }
                HoverHandler { id: sh; cursorShape: Qt.PointingHandCursor }
                TapHandler {
                    id: st
                    onTapped: { root.done(); Ryoku.ShellState.requestSurface("settings", ""); }
                }
            }
        }
    }
}
