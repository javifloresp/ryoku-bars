import QtQuick
import shell.services as Ryoku
import Lithic

// The control center: the switches, the tools and the ways out on one side, all
// the sound on the other. What closes your work asks for a second press.
Item {
    id: root
    signal leave(var then)
    property string screenName: ""
    property bool live: false
    property bool calm: false
    readonly property var hints: [["↑ ↓", "Volumen"], ["M", "Silenciar"]]
    implicitWidth: 860
    implicitHeight: 404
    readonly property var sink: Ryoku.Audio.sink && Ryoku.Audio.sink.audio ? Ryoku.Audio.sink.audio : null
    readonly property var source: Ryoku.Audio.source && Ryoku.Audio.source.audio ? Ryoku.Audio.source.audio : null
    readonly property var paired: Array.from(Ryoku.BluetoothPower.devices || []).filter(d => d.connected)
    readonly property bool wired: Ryoku.Network.kind === "ethernet"
    property string sure: ""
    onLiveChanged: sure = ""
    Timer { interval: 4000; running: root.sure !== ""; onTriggered: root.sure = "" }

    function key(event) {
        if ((event.key === Qt.Key_Up || event.key === Qt.Key_Down) && root.sink)
            root.sink.volume = Math.max(0, Math.min(Math.max(1, Number(root.sink.volume)), Number(root.sink.volume) + (event.key === Qt.Key_Up ? 1 : -1) * Ryoku.Audio.volumeStep / 100));
        else if (event.key === Qt.Key_M && root.sink)
            root.sink.muted = !root.sink.muted;
        else
            return false;
        return true;
    }
    function ask(surface) { root.leave(() => Ryoku.ShellState.requestSurface(surface, root.screenName)); }

    component Name: AwText { height: 34; verticalAlignment: Text.AlignVCenter; leftPadding: 4; font.pixelSize: 12; font.weight: Font.DemiBold; color: AwInk.fg2 }
    Column {
        width: 424
        readonly property real quarter: (width - 24) / 4
        id: tiles
        Row {
            spacing: 8
            AwTile { width: 208; height: 76; icon: root.wired ? "lan" : Ryoku.Toggles.wifiOn ? "wifi" : "wifi_off"; title: root.wired ? "Red" : "Wi‑Fi"; note: root.wired ? "Cable conectado" : Ryoku.Network.activeSsid || (Ryoku.Toggles.wifiOn ? "Sin conexión" : "Apagado"); on: root.wired || Ryoku.Toggles.wifiOn; onClicked: if (!root.wired) Ryoku.Toggles.toggleWifi() }
            AwTile { width: 208; height: 76; icon: Ryoku.Toggles.btOn ? "bluetooth" : "bluetooth_disabled"; title: "Bluetooth"; note: !Ryoku.Toggles.btOn ? "Apagado" : root.paired.length > 0 ? Ryoku.BtLink.label(root.paired[0]) : "Encendido"; on: Ryoku.Toggles.btOn; onClicked: Ryoku.Toggles.toggleBt() }
        }
        Item { width: 1; height: 8 }
        Row {
            spacing: 8
            AwTile { objectName: "dnd"; width: tiles.quarter; height: 84; icon: Ryoku.Toggles.dnd ? "notifications_off" : "notifications"; title: "No molestar"; on: Ryoku.Toggles.dnd; onClicked: Ryoku.Toggles.toggleDnd() }
            AwTile { width: tiles.quarter; height: 84; icon: "nightlight"; title: "Luz nocturna"; on: Ryoku.Toggles.nightOn; onClicked: Ryoku.Toggles.toggleNight() }
            AwTile { width: tiles.quarter; height: 84; icon: "coffee"; title: "Sin dormir"; on: Ryoku.Toggles.keepAwake; onClicked: Ryoku.Toggles.toggleCaffeine() }
            AwTile { width: tiles.quarter; height: 84; icon: "sports_esports"; title: "Modo juego"; on: Ryoku.Toggles.gameMode; onClicked: Ryoku.Toggles.toggleGame() }
        }
        Name { text: "Herramientas" }
        Row {
            spacing: 8
            Repeater {
                model: [["photo_camera", "Captura", "screenshot"], ["wallpaper", "Fondo", "wallpaper-picker"], ["keyboard", "Atajos", "cheatsheet"], ["settings", "Ajustes", "settings"]]
                AwTile { required property var modelData; objectName: modelData[2]; width: tiles.quarter; height: 84; icon: modelData[0]; title: modelData[1]; onClicked: root.ask(modelData[2]) }
            }
        }
        Name { text: "Sesión" }
        Row {
            spacing: 8
            Repeater {
                model: [["lock", "Bloquear", "lock", false], ["bedtime", "Suspender", "suspend", false], ["logout", "Salir", "logout", true], ["restart_alt", "Reiniciar", "reboot", true], ["power_settings_new", "Apagar", "shutdown", true]]
                AwTile {
                    required property var modelData
                    objectName: modelData[2]
                    width: (424 - 32) / 5
                    height: 84
                    icon: modelData[0]
                    alarm: root.sure === modelData[2]
                    title: alarm ? "¿Seguro?" : modelData[1]
                    onClicked: {
                        if (modelData[3] && !alarm) {
                            root.sure = modelData[2];
                            return;
                        }
                        const what = modelData[2];
                        root.leave(() => Ryoku.SessionActions.run(what));
                    }
                }
            }
        }
    }

    AwCard {
        x: 436
        width: 424
        height: 404
        AwGauge { objectName: "volumen"; x: 16; y: 16; width: parent.width - 32; height: 48; title: "Volumen"; audio: root.sink; on: "volume_up"; off: "volume_off" }
        AwGauge { x: 16; y: 72; width: parent.width - 32; height: 48; title: "Micrófono"; audio: root.source; on: "mic"; off: "mic_off" }
        AwText { x: 20; y: 134; font.pixelSize: 14; font.weight: Font.DemiBold; text: "Por dónde sale" }
        Column {
            x: 12
            y: 160
            width: parent.width - 24
            Repeater {
                model: Array.from(Ryoku.Audio.outputs || []).filter(n => Ryoku.Audio.alive(n)).slice(0, 3)
                AwRow {
                    required property var modelData
                    height: 38
                    lit: Ryoku.Audio.sink !== null && Ryoku.Audio.sink.name === modelData.name
                    icon: Ryoku.Audio.nodeIcon(modelData)
                    title: Ryoku.Audio.nodeLabel(modelData)
                    onClicked: Ryoku.Audio.setOutput(modelData)
                }
            }
        }
        AwText { x: 20; y: 282; font.pixelSize: 14; font.weight: Font.DemiBold; text: "Volumen de cada app" }
        Column {
            id: apps
            readonly property var streams: Array.from(Ryoku.Audio.streams || []).filter(n => n && n.audio).slice(0, 2)
            x: 20
            y: 308
            width: parent.width - 40
            spacing: 6
            AwText { visible: apps.streams.length === 0; quiet: true; font.pixelSize: 12; text: "Ninguna app suena ahora" }
            Repeater {
                model: apps.streams
                Item {
                    id: app
                    required property var modelData
                    width: parent.width
                    height: 38
                    AwText { width: parent.width - 60; font.pixelSize: 12; text: Ryoku.Audio.streamName(app.modelData) }
                    AwText { anchors.right: parent.right; font.pixelSize: 12; quiet: true; text: Math.round(app.modelData.audio.volume * 100) + "%" }
                    AwPull { y: 17; width: parent.width; part: app.modelData.audio.volume; onMoved: part => app.modelData.audio.volume = part }
                }
            }
        }
    }
}
