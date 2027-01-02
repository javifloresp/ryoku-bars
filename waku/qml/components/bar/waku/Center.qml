import QtQuick
import Quickshell
import shell.services as Ryoku
import Lithic
import "WeatherGlyph.js" as WeatherGlyph

// The control center, which comes out of the right side of the frame.
Item {
    id: root
    property string screenName: ""
    property string popup: ""
    property bool shown: false
    readonly property Item box: sheet.box
    signal opened()
    width: 392 + Prefs.s.border
    function toggle() {
        if (root.popup !== "" && !gone.running) {
            root.close();
            return;
        }
        gone.stop();
        root.opened();
        root.popup = "center";
        ready.restart();
    }
    function close() {
        if (root.popup === "" || gone.running)
            return;
        ready.stop();
        root.shown = false;
        gone.restart();
    }
    function ask(surface) {
        root.close();
        Ryoku.ShellState.requestSurface(surface, root.screenName);
    }
    Timer { id: ready; interval: 24; onTriggered: root.shown = true }
    Timer { id: gone; interval: Prefs.ms(200) + 30; onTriggered: root.popup = "" }

    SystemClock { id: clock; precision: SystemClock.Minutes }
    readonly property var es: Qt.locale("es")
    readonly property int hour: clock.date.getHours()
    readonly property var sinkAudio: Ryoku.Audio.sink && Ryoku.Audio.sink.audio ? Ryoku.Audio.sink.audio : null
    readonly property var sourceAudio: Ryoku.Audio.source && Ryoku.Audio.source.audio ? Ryoku.Audio.source.audio : null
    readonly property var paired: Ryoku.BluetoothPower.devices.filter(d => d.connected)

    Sheet {
        id: sheet
        width: parent.width - Prefs.s.border
        height: parent.height
        edge: "right"
        border: Prefs.s.border
        shown: root.shown
        wide: 376
        tall: Math.min(height - border * 2, page.implicitHeight + 40)
        Column {
            id: page
            x: 20
            y: 20
            width: parent.width - 40
            spacing: 8
            visible: root.popup !== ""
            readonly property real half: (width - spacing) / 2
            readonly property real quarter: (width - spacing * 3) / 4

            WkText { color: WkInk.sel; font.weight: Font.DemiBold; text: root.hour < 6 || root.hour >= 19 ? "Buenas noches" : root.hour < 12 ? "Buenos días" : "Buenas tardes" }
            Row {
                spacing: 14
                bottomPadding: 6
                WkText { font.pixelSize: 38; font.weight: Font.DemiBold; font.features: { "tnum": 1 }; text: String(Prefs.s.clock24 ? root.hour : root.hour % 12 || 12).padStart(2, "0") + ":" + String(clock.date.getMinutes()).padStart(2, "0") }
                Column {
                    anchors.verticalCenter: parent.verticalCenter
                    WkText { font.capitalization: Font.Capitalize; text: root.es.dayName(clock.date.getDay(), Locale.LongFormat) }
                    WkTag { text: clock.date.getDate() + " de " + root.es.monthName(clock.date.getMonth(), Locale.LongFormat) }
                }
            }
            Row {
                spacing: page.spacing
                WkTile { width: Ryoku.Network.wifiPresent ? page.half : page.width; icon: Ryoku.Network.kind === "ethernet" ? "lan" : Ryoku.Toggles.wifiOn ? "wifi" : "wifi_off"; title: Ryoku.Network.kind === "ethernet" ? "Red" : "Wi‑Fi"; note: Ryoku.Network.kind === "ethernet" ? "Cable conectado" : Ryoku.Network.activeSsid || (Ryoku.Toggles.wifiOn ? "Sin conexión" : "Apagado"); on: Ryoku.Network.kind === "ethernet" || Ryoku.Toggles.wifiOn; onClicked: if (Ryoku.Network.kind !== "ethernet") Ryoku.Toggles.toggleWifi() }
                WkTile { visible: Ryoku.Network.wifiPresent; width: page.half; icon: Ryoku.Toggles.btOn ? "bluetooth" : "bluetooth_disabled"; title: "Bluetooth"; note: !Ryoku.Toggles.btOn ? "Apagado" : root.paired.length > 0 ? Ryoku.BtLink.label(root.paired[0]) : "Encendido"; on: Ryoku.Toggles.btOn; onClicked: Ryoku.Toggles.toggleBt() }
            }
            Row {
                spacing: page.spacing
                WkTile { objectName: "dnd"; width: page.quarter; icon: Ryoku.Toggles.dnd ? "notifications_off" : "notifications"; title: "Silencio"; on: Ryoku.Toggles.dnd; onClicked: Ryoku.Toggles.toggleDnd() }
                WkTile { width: page.quarter; icon: "nightlight"; title: "Noche"; on: Ryoku.Toggles.nightOn; onClicked: Ryoku.Toggles.toggleNight() }
                WkTile { width: page.quarter; icon: "coffee"; title: "Despierto"; on: Ryoku.Toggles.keepAwake; onClicked: Ryoku.Toggles.toggleCaffeine() }
                WkTile { width: page.quarter; icon: "sports_esports"; title: "Juego"; on: Ryoku.Toggles.gameMode; onClicked: Ryoku.Toggles.toggleGame() }
            }
            WkGauge { width: page.width; title: "Volumen"; audio: root.sinkAudio; on: "volume_up"; off: "volume_off" }
            WkGauge { width: page.width; title: "Micrófono"; audio: root.sourceAudio; on: "mic"; off: "mic_off" }
            WkTag { height: 24; verticalAlignment: Text.AlignBottom; text: "Acciones" }
            Row {
                spacing: page.spacing
                WkTile { width: page.quarter; icon: "photo_camera"; title: "Captura"; onClicked: root.ask("screenshot") }
                WkTile { width: page.quarter; icon: "wallpaper"; title: "Fondo"; onClicked: root.ask("wallpaper-picker") }
                WkTile { width: page.quarter; icon: "keyboard"; title: "Atajos"; onClicked: root.ask("cheatsheet") }
                WkTile { width: page.quarter; icon: "settings"; title: "Ajustes"; onClicked: root.ask("settings") }
            }
            WkTag { visible: Ryoku.Weather.available; height: 24; verticalAlignment: Text.AlignBottom; text: "Clima en " + Ryoku.Weather.city }
            Rectangle {
                visible: Ryoku.Weather.available
                width: page.width
                height: 70
                radius: 6
                color: WkInk.field
                Glyph { x: 14; anchors.verticalCenter: parent.verticalCenter; name: WeatherGlyph.name(Ryoku.Weather.current ? Ryoku.Weather.current.icon : ""); size: 26; ink: WkInk.sel }
                WkText { x: 52; anchors.verticalCenter: parent.verticalCenter; font.pixelSize: 22; font.weight: Font.DemiBold; text: Ryoku.Weather.temp }
                Row {
                    anchors { right: parent.right; rightMargin: 8; verticalCenter: parent.verticalCenter }
                    Repeater {
                        model: Ryoku.Weather.daily.slice(0, 3)
                        Column {
                            id: day
                            required property var modelData
                            required property int index
                            width: 62
                            spacing: 2
                            WkTag { width: parent.width; horizontalAlignment: Text.AlignHCenter; font.capitalization: Font.Capitalize; text: day.index === 0 ? "Hoy" : root.es.dayName((clock.date.getDay() + day.index) % 7, Locale.ShortFormat).replace(".", "") }
                            Glyph { anchors.horizontalCenter: parent.horizontalCenter; name: WeatherGlyph.name(day.modelData.icon); size: 17; ink: WkInk.fg2 }
                            WkTag { width: parent.width; horizontalAlignment: Text.AlignHCenter; text: Math.round(day.modelData.lo) + "° " + Math.round(day.modelData.hi) + "°" }
                        }
                    }
                }
            }
        }
    }
}
