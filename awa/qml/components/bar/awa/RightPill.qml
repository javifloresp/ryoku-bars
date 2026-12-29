import QtQuick
import shell.services as Ryoku
import Ryoku.Ui.Singletons
import "WeatherGlyph.js" as WeatherGlyph

// The machine, Claude and Tsuba, the weather and the rest. Each one opens its
// section of the island.
Pill {
    id: root
    // the open section, or nothing
    property string section: ""
    signal asked(string key)
    // what is left beside the open island. When it does not all fit, the weather
    // goes first, then the words, then Bluetooth, whose section is the network's,
    // and last the figures of the machine
    property real room: 10000
    readonly property int tight: {
        const meters = Prefs.s.showSystem ? (Ryoku.StatsFeed.gpuAvailable ? 3 : 2) : 0;
        const calls = tsubaKey.calls > 0, busy = tsubaKey.busy > 0;
        // each thing with the space after it, as wide as it is drawn
        const wide = level => 12 + meters * (level > 3 ? 34 : 76) + 64
            + (Prefs.s.showNetwork ? 32 : 0)
            + (level < 3 && Prefs.s.showBluetooth && Ryoku.BluetoothPower.available ? 32 : 0)
            + (level < 1 && Prefs.s.showWeather && Ryoku.Weather.available ? 66 : 0)
            + (aiKey.has ? 74 + (level < 2 ? 50 : 0) : 0)
            + (tsubaKey.has ? 32 + (calls || busy ? 28 : 0) + (level < 2 ? (calls ? 48 : 0) + (busy ? 50 : 0) : 0) : 0);
        return [0, 1, 2, 3].find(level => wide(level) <= root.room) ?? 4;
    }

    // the readings are only taken while they show
    function follow(on) {
        Ryoku.Sysinfo.setActive(root, on);
        Ryoku.StatsFeed.setActive(root, on);
    }
    readonly property bool measuring: Prefs.s.showSystem
    onMeasuringChanged: follow(measuring)
    Component.onCompleted: { root.follow(root.measuring); ClaudeUsage.users += 1; }
    Component.onDestruction: { root.follow(false); ClaudeUsage.users -= 1; }

    readonly property var sinkAudio: Ryoku.Audio.sink && Ryoku.Audio.sink.audio ? Ryoku.Audio.sink.audio : null
    readonly property real volume: sinkAudio ? Number(sinkAudio.volume) || 0 : 0
    readonly property bool muted: sinkAudio ? sinkAudio.muted === true : false

    AwMeter { bare: root.tight > 3; objectName: "seña-cpu"; visible: Prefs.s.showSystem; open: root.section === "system"; icon: "memory"; part: Ryoku.Sysinfo.cpu; alarm: part >= 0.9 || Ryoku.Sysinfo.hasTemp && Ryoku.Sysinfo.tempC >= 88; onActivated: root.asked("system") }
    AwMeter { bare: root.tight > 3; visible: Prefs.s.showSystem && Ryoku.StatsFeed.gpuAvailable; open: root.section === "system"; icon: "developer_board"; part: Ryoku.StatsFeed.gpuPct / 100; alarm: Ryoku.StatsFeed.gpuTempC >= 85; onActivated: root.asked("system") }
    AwMeter { bare: root.tight > 3; visible: Prefs.s.showSystem; open: root.section === "system"; icon: "memory_alt"; part: Ryoku.Sysinfo.mem; alarm: part >= 0.9; onActivated: root.asked("system") }

    // Claude and the agents, on their own ground
    Rectangle {
        visible: aiKey.has || tsubaKey.has
        width: ai.width
        height: 30
        radius: 15
        color: AwInk.card
        Row {
            id: ai
            AwMeter {
                id: aiKey
                objectName: "seña-claude"
                readonly property bool has: Prefs.s.showAi && ClaudeUsage.session !== null
                visible: has
                open: root.section === "claude"
                part: ClaudeUsage.session ? Number(ClaudeUsage.session.pct) / 100 : 0
                // "Sesión (5 h)" or "Semana"
                note: ClaudeUsage.session && root.tight < 2 ? String(ClaudeUsage.session.nombre).split(" ")[0].toLowerCase() : ""
                alarm: ClaudeUsage.session !== null && Number(ClaudeUsage.session.pct) >= ClaudeUsage.warn
                onActivated: root.asked("claude")
                // a spark of eight rays
                Repeater {
                    model: 4
                    Rectangle { required property int index; anchors.centerIn: parent; width: 1.8; height: 12; radius: 0.9; rotation: index * 45; antialiasing: true; color: AwInk.amber }
                }
            }
            Item {
                id: tsubaKey
                objectName: "seña-tsuba"
                readonly property int calls: TsubaAgents.waiting.length
                readonly property int busy: TsubaAgents.working.length
                readonly property bool open: root.section === "tsuba"
                readonly property bool has: Prefs.s.showTsuba && TsubaAgents.present
                visible: has
                width: 30 + says.width + (says.width > 0 ? 10 : 0)
                height: 30
                Rectangle { anchors.fill: parent; radius: 15; color: tsubaKey.open ? AwInk.lift : AwInk.field; opacity: tsubaKey.open || over.hovered ? 1 : 0; Behavior on opacity { NumberAnimation { duration: Prefs.ms(130) } } }
                AwMark { x: 7; anchors.verticalCenter: parent.verticalCenter; width: 17; height: 17; idle: tsubaKey.calls + tsubaKey.busy + TsubaAgents.finished.length === 0 }
                // who waits for you is said in words; who works, if nobody waits, too
                Row {
                    id: says
                    x: 30
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 6
                    AwText { visible: tsubaKey.calls > 0; font.pixelSize: 12; font.weight: Font.DemiBold; color: AwInk.amber; text: tsubaKey.calls + (root.tight > 1 ? "" : tsubaKey.calls === 1 ? " espera" : " esperan") }
                    AwText { visible: tsubaKey.busy > 0; font.pixelSize: 12; font.weight: Font.DemiBold; color: AwInk.fg; text: tsubaKey.busy + (root.tight > 1 ? "" : tsubaKey.busy === 1 ? " trabaja" : " trabajan") }
                }
                HoverHandler { id: over; cursorShape: Qt.PointingHandCursor }
                TapHandler { gesturePolicy: TapHandler.ReleaseWithinBounds; onTapped: root.asked("tsuba") }
                TapHandler { gesturePolicy: TapHandler.ReleaseWithinBounds; acceptedButtons: Qt.RightButton; onTapped: TsubaAgents.open(null) }
            }
        }
    }

    AwKey {
        objectName: "seña-clima"
        visible: Prefs.s.showWeather && Ryoku.Weather.available && root.tight < 1
        open: root.section === "home"
        icon: WeatherGlyph.name(Ryoku.Weather.current ? Ryoku.Weather.current.icon : "")
        value: String(Ryoku.Weather.temp).replace(/[CF]$/, "")
        onActivated: root.asked("home")
    }
    AwKey {
        objectName: "seña-wifi"
        visible: Prefs.s.showNetwork
        open: root.section === "net"
        readonly property real level: Ryoku.Network.level * 100
        icon: Ryoku.Network.kind === "ethernet" ? "lan" : Ryoku.Network.kind !== "wifi" ? "wifi_off" : level > 66 ? "wifi" : level > 33 ? "wifi_2_bar" : "wifi_1_bar"
        ink: icon === "wifi_off" ? AwInk.amber : AwInk.fg2
        onActivated: root.asked("net")
        onSecondary: Bus.run("hub open network")
    }
    AwKey {
        objectName: "seña-bluetooth"
        visible: Prefs.s.showBluetooth && Ryoku.BluetoothPower.available && root.tight < 3
        open: root.section === "net"
        icon: !Ryoku.Toggles.btOn ? "bluetooth_disabled" : Ryoku.BluetoothPower.devices.some(d => d.connected) ? "bluetooth_connected" : "bluetooth"
        ink: Ryoku.Toggles.btOn ? AwInk.fg2 : AwInk.fg3
        onActivated: root.asked("net")
        onSecondary: Ryoku.Toggles.toggleBt()
    }
    // the wheel changes it, the right button mutes it
    AwKey {
        objectName: "seña-volumen"
        open: root.section === "center"
        icon: root.muted ? "volume_off" : root.volume > 0.5 ? "volume_up" : root.volume > 0 ? "volume_down" : "volume_mute"
        ink: root.muted ? AwInk.fg3 : AwInk.fg2
        onActivated: root.asked("center")
        onSecondary: if (root.sinkAudio) root.sinkAudio.muted = !root.muted
        onWheeled: steps => {
            if (root.sinkAudio)
                root.sinkAudio.volume = Math.max(0, Math.min(Math.max(1, root.volume), root.volume + steps * Ryoku.Audio.volumeStep / 100));
        }
    }
    AwKey {
        objectName: "seña-notifications"
        open: root.section === "notices"
        icon: Ryoku.Toggles.dnd ? "notifications_off" : "notifications"
        ink: Ryoku.Toggles.dnd ? AwInk.fg3 : Ryoku.Notifs.hasUnread ? AwInk.sel : AwInk.fg2
        onActivated: root.asked("notices")
        onSecondary: Ryoku.Toggles.toggleDnd()
    }
}
