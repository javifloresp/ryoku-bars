import QtQuick
import Quickshell
import shell.services as Ryoku
import Lithic
import "WeatherGlyph.js" as WeatherGlyph

// The dashboard's first page: the weather, you, the time, the month, the
// machine and what plays.
Item {
    id: root
    property bool live: false
    width: 756
    height: 336
    SystemClock { id: clock; precision: SystemClock.Minutes }
    readonly property var es: Qt.locale("es")
    readonly property date today: clock.date
    readonly property int lead: (new Date(today.getFullYear(), today.getMonth(), 1).getDay() + 6) % 7
    readonly property int length: new Date(today.getFullYear(), today.getMonth() + 1, 0).getDate()
    readonly property int hour: today.getHours()
    onLiveChanged: Ryoku.Session.watchers = Math.max(0, Ryoku.Session.watchers + (live ? 1 : -1))

    WkCard {
        width: 190; height: 96
        Glyph { x: 18; anchors.verticalCenter: parent.verticalCenter; name: WeatherGlyph.name(Ryoku.Weather.current ? Ryoku.Weather.current.icon : ""); size: 42; ink: WkInk.sel }
        Column {
            x: 76; width: parent.width - 86; anchors.verticalCenter: parent.verticalCenter
            WkText { font.pixelSize: 24; font.weight: Font.DemiBold; color: WkInk.sel; text: Ryoku.Weather.available ? Ryoku.Weather.temp : "—" }
            WkTag { width: parent.width; text: Ryoku.Weather.available ? Ryoku.Weather.city : "Sin datos" }
        }
    }
    WkCard {
        x: 200; width: 376; height: 96
        Rectangle { x: 18; anchors.verticalCenter: parent.verticalCenter; width: 60; height: 60; radius: 30; color: WkInk.tint; WkMark { anchors.centerIn: parent; width: 36; height: 36 } }
        Column {
            x: 94; width: parent.width - 108; anchors.verticalCenter: parent.verticalCenter; spacing: 3
            WkText { width: parent.width; font.pixelSize: 17; font.weight: Font.DemiBold; text: (root.hour < 6 || root.hour >= 19 ? "Buenas noches, " : root.hour < 12 ? "Buenos días, " : "Buenas tardes, ") + Ryoku.Session.user }
            WkText { width: parent.width; quiet: true; font.pixelSize: 12; text: "Encendida hace " + Ryoku.Session.uptimeText }
            WkText { width: parent.width; quiet: true; font.pixelSize: 12; text: TsubaAgents.waiting.length > 0 ? TsubaAgents.waiting.length + " en Tsuba te esperan" : TsubaAgents.working.length > 0 ? TsubaAgents.working.length + " trabajando en Tsuba" : "Tsuba en calma"; color: TsubaAgents.waiting.length > 0 ? WkInk.amber : WkInk.fg3 }
        }
    }
    WkCard {
        y: 106; width: 110; height: 230
        Column {
            anchors.centerIn: parent
            spacing: 2
            WkText { anchors.horizontalCenter: parent.horizontalCenter; font.pixelSize: 40; font.weight: Font.Bold; font.features: { "tnum": 1 }; color: WkInk.sel; text: String(Prefs.s.clock24 ? root.hour : root.hour % 12 || 12).padStart(2, "0") }
            Row { anchors.horizontalCenter: parent.horizontalCenter; spacing: 5; Repeater { model: 3; Rectangle { width: 5; height: 5; radius: 2.5; color: WkInk.fg3 } } }
            WkText { anchors.horizontalCenter: parent.horizontalCenter; font.pixelSize: 40; font.weight: Font.Bold; font.features: { "tnum": 1 }; text: String(root.today.getMinutes()).padStart(2, "0") }
            WkTag { anchors.horizontalCenter: parent.horizontalCenter; font.capitalization: Font.Capitalize; text: root.es.dayName(root.today.getDay(), Locale.LongFormat) }
        }
    }
    WkCard {
        x: 120; y: 106; width: 370; height: 230
        WkText { y: 10; width: parent.width; horizontalAlignment: Text.AlignHCenter; font.weight: Font.DemiBold; font.capitalization: Font.Capitalize; color: WkInk.sel; text: root.es.monthName(root.today.getMonth(), Locale.LongFormat) + " " + root.today.getFullYear() }
        Grid {
            x: 14; y: 34; columns: 7
            Repeater {
                model: ["Lu", "Ma", "Mi", "Ju", "Vi", "Sá", "Do"]
                WkTag { required property string modelData; width: 342 / 7; height: 24; horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter; text: modelData }
            }
            Repeater {
                model: 42
                Item {
                    id: day
                    required property int index
                    readonly property int number: index - root.lead + 1
                    readonly property bool now: number === root.today.getDate()
                    width: 342 / 7; height: 27
                    Rectangle { visible: day.now; anchors.centerIn: parent; width: 26; height: 26; radius: 13; color: WkInk.sel }
                    WkText { visible: day.number > 0 && day.number <= root.length; anchors.centerIn: parent; font.pixelSize: 12; text: String(day.number); color: day.now ? WkInk.inkOnSel : day.index % 7 > 4 ? WkInk.fg3 : WkInk.fg }
                }
            }
        }
    }
    WkCard {
        x: 500; y: 106; width: 76; height: 230
        Column {
            anchors.centerIn: parent
            spacing: 14
            WkRing { icon: "memory"; part: Ryoku.Sysinfo.cpu; alarm: part >= 0.9 }
            WkRing { icon: "memory_alt"; part: Ryoku.Sysinfo.mem; alarm: part >= 0.9 }
            WkRing { icon: "hard_drive"; part: Disks.main ? Disks.main.pct / 100 : 0; alarm: part >= 0.9 }
        }
    }
    WkCard {
        id: tune
        readonly property var player: Ryoku.Media.player
        x: 586; width: 170; height: 336
        WkDisc { y: 18; anchors.horizontalCenter: parent.horizontalCenter; width: 118; height: 118 }
        WkText { x: 12; y: 152; width: parent.width - 24; horizontalAlignment: Text.AlignHCenter; font.weight: Font.DemiBold; wrapMode: Text.Wrap; maximumLineCount: 2; color: WkInk.sel; text: tune.player ? tune.player.trackTitle || "Sin título" : "Nada sonando" }
        WkTag { x: 12; y: 192; width: parent.width - 24; horizontalAlignment: Text.AlignHCenter; text: tune.player ? Ryoku.Theme.joinArtists(tune.player.trackArtists, tune.player.trackArtist) : "" }
        Row {
            y: 226; anchors.horizontalCenter: parent.horizontalCenter; spacing: 6
            WkRound { width: 38; enabled: tune.player !== null; icon: "skip_previous"; onClicked: tune.player.previous() }
            WkRound { width: 52; main: true; enabled: tune.player !== null; icon: Ryoku.Media.playing ? "pause" : "play_arrow"; onClicked: Ryoku.Media.toggle() }
            WkRound { width: 38; enabled: tune.player !== null; icon: "skip_next"; onClicked: tune.player.next() }
        }
        WkGauge { x: 12; y: 282; width: parent.width - 24; height: 38; title: ""; audio: Ryoku.Audio.sink && Ryoku.Audio.sink.audio ? Ryoku.Audio.sink.audio : null; on: "volume_up"; off: "volume_off" }
    }
}
