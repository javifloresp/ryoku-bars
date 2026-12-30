import QtQuick
import Quickshell
import shell.services as Ryoku
import Ryoku.Ui.Singletons
import "WeatherGlyph.js" as WeatherGlyph

// The right of the bar: the machine, Claude and Tsuba, the weather, what is
// connected, the notices, the wallpapers and the way out. Each sign opens its section.
Row {
    id: root
    // the section that is open and, if it is not its own, the sign it came out of
    property string section: ""
    property string via: ""
    signal asked(string key, string via)
    function lit(name) { return section !== "" && (via !== "" ? via : section) === name; }
    // nobody sees the bar: nothing is read for it
    property bool hidden: false
    spacing: 8

    // where each sign is, in the coordinates of the bar; the ones that do not show
    // are not there
    readonly property var places: {
        const at = (pane, sign) => pane.visible && sign.visible ? Qt.rect(root.x + pane.x + sign.x, root.y, sign.width, 30) : undefined;
        return {
            system: machine.visible ? Qt.rect(root.x + machine.x, root.y, machine.width, 30) : undefined,
            claude: at(minds, claude), tsuba: at(minds, tsuba), weather: at(sky, weather),
            volume: at(links, volume), bluetooth: at(links, bluetooth), net: at(links, net), notices: at(post, bell), walls: at(door, walls), power: at(door, power)
        };
    }

    // What is left up to the time. When it does not all fit, the name of the network
    // goes first, then the words, the weather, Bluetooth, whose section is the
    // network's, and last the figures of the machine. What something takes is asked
    // of its words, which are as wide seen or not.
    property real room: 10000
    readonly property int tight: {
        const word = t => t.implicitWidth + 6, pane = l => { const w = l.filter(n => n > 0); return w.length > 0 ? w.reduce((a, b) => a + b, 8) : 0; };
        const plain = 30, told = 38 - 6;
        const wide = level => pane(Prefs.s.showSystem ? [cpu, gpu, mem].filter(m => m !== gpu || gpu.has).map(m => level > 4 ? plain : 41 + full.implicitWidth) : [])
            + pane([claude.has ? told + full.implicitWidth + 6 + (level < 2 ? word(span) : 0) : 0,
                tsuba.has ? (tsuba.calls + tsuba.busy === 0 ? plain : told + (tsuba.calls > 0 ? word(level < 2 ? callsLong : callsShort) : 0) + (tsuba.busy > 0 ? word(level < 2 ? busyLong : busyShort) : 0)) : 0])
            + pane([weather.has && level < 3 ? told + word(degrees) : 0])
            + pane([plain, bluetooth.has && level < 4 ? plain : 0, Prefs.s.showNetwork ? (level < 1 ? told + 6 + ssid.width : plain) : 0])
            + pane([bell.fresh > 0 ? told + word(count) : plain]) + pane([Prefs.s.showWalls ? plain : 0, Prefs.s.showPower ? plain : 0]) - 8;
        return [0, 1, 2, 3, 4].find(level => wide(level) <= root.room) ?? 5;
    }

    readonly property bool measuring: Prefs.s.showSystem && !hidden
    onMeasuringChanged: follow(measuring)
    function follow(on) {
        Ryoku.Sysinfo.setActive(root, on);
        Ryoku.StatsFeed.setActive(root, on);
    }
    readonly property bool asking: Prefs.s.showAi && !hidden
    property bool counted: false
    onAskingChanged: ask(asking)
    function ask(on) {
        if (on === counted)
            return;
        counted = on;
        ClaudeUsage.users += on ? 1 : -1;
    }
    Component.onCompleted: { follow(measuring); ask(asking); }
    Component.onDestruction: { follow(false); ask(false); }

    // a figure of the machine, with room for two digits so the bar stays still
    component Meter: EnSign {
        id: meter
        readonly property Item figure: said
        on: root.lit("system")
        onActivated: root.asked("system", "system")
        words: EnText { id: said; visible: root.tight < 5; width: Math.max(two.width, implicitWidth); font.pixelSize: 12; font.weight: Font.DemiBold; font.features: { "tnum": 1 }; color: meter.alarm ? EnInk.amber : EnInk.fg; text: Math.round(meter.part * 100) + "%" }
    }
    component Word: EnText { font.pixelSize: 12; font.weight: Font.DemiBold; font.features: { "tnum": 1 } }
    TextMetrics { id: two; font.family: EnInk.sans; font.pixelSize: 12; font.weight: Font.DemiBold; text: "00%" }
    // counted for the room even when it is less, so a figure that grows moves nothing
    Word { id: full; visible: false; text: "100%" }

    EnPane {
        id: machine
        objectName: "seña-equipo"
        visible: Prefs.s.showSystem
        Meter { id: cpu; icon: "memory"; part: Ryoku.Sysinfo.cpu; alarm: part >= 0.9 || Ryoku.Sysinfo.hasTemp && Ryoku.Sysinfo.tempC >= 88 }
        Meter { id: gpu; readonly property bool has: Ryoku.StatsFeed.gpuAvailable; visible: has; icon: "developer_board"; part: Ryoku.StatsFeed.gpuPct / 100; alarm: Ryoku.StatsFeed.gpuTempC >= 85 }
        Meter { id: mem; icon: "memory_alt"; part: Ryoku.Sysinfo.mem; alarm: part >= 0.9 }
    }
    EnPane {
        id: minds
        visible: claude.has || tsuba.has
        EnSign {
            id: claude
            objectName: "seña-claude"
            readonly property bool has: Prefs.s.showAi && ClaudeUsage.session !== null
            visible: has
            on: root.lit("claude")
            part: ClaudeUsage.session ? Number(ClaudeUsage.session.pct) / 100 || 0 : 0
            alarm: ClaudeUsage.session !== null && Number(ClaudeUsage.session.pct) >= ClaudeUsage.warn
            onActivated: root.asked("claude", "claude")
            // a spark of eight rays
            Repeater {
                model: 4
                Rectangle { required property int index; anchors.centerIn: parent; width: 1.6; height: 11; radius: 0.8; rotation: index * 45; antialiasing: true; color: EnInk.amber }
            }
            words: [
                Word { id: used; color: claude.alarm ? EnInk.amber : EnInk.fg; text: Math.round(claude.part * 100) + "%" },
                // "Sesión (5 h)" or "Semana"
                EnText { id: span; visible: root.tight < 2; font.pixelSize: 12; quiet: true; text: ClaudeUsage.session ? String(ClaudeUsage.session.nombre || "").split(" ")[0].toLowerCase() : "" }
            ]
        }
        EnSign {
            id: tsuba
            objectName: "seña-tsuba"
            readonly property int calls: TsubaAgents.waiting.length
            readonly property int busy: TsubaAgents.working.length
            readonly property bool has: Prefs.s.showTsuba && TsubaAgents.present
            visible: has
            on: root.lit("tsuba")
            onActivated: root.asked("tsuba", "tsuba")
            onSecondary: TsubaAgents.open(null)
            EnMark { anchors.centerIn: parent; width: 17; height: 17; idle: tsuba.calls + tsuba.busy + TsubaAgents.finished.length === 0 }
            words: [
                Word { id: callsLong; visible: tsuba.calls > 0 && root.tight < 2; color: EnInk.amber; text: tsuba.calls + (tsuba.calls === 1 ? " espera" : " esperan") },
                Word { id: callsShort; visible: tsuba.calls > 0 && root.tight > 1; color: EnInk.amber; text: tsuba.calls },
                Word { id: busyLong; visible: tsuba.busy > 0 && root.tight < 2; text: tsuba.busy + (tsuba.busy === 1 ? " trabaja" : " trabajan") },
                Word { id: busyShort; visible: tsuba.busy > 0 && root.tight > 1; text: tsuba.busy }
            ]
        }
    }
    EnPane {
        id: sky
        visible: weather.has && root.tight < 3
        EnSign {
            id: weather
            objectName: "seña-clima"
            readonly property bool has: Prefs.s.showWeather && Ryoku.Weather.available === true
            on: root.lit("weather")
            icon: WeatherGlyph.name(Ryoku.Weather.current ? Ryoku.Weather.current.icon : "")
            ink: EnInk.sel
            onActivated: root.asked("day", "weather")
            words: Word { id: degrees; text: String(Ryoku.Weather.temp || "").replace(/[CF]$/, "") }
        }
    }
    EnPane {
        id: links
        // the wheel changes it, the right button mutes it
        EnSign {
            id: volume
            objectName: "seña-volumen"
            readonly property var sink: Ryoku.Audio.sink && Ryoku.Audio.sink.audio ? Ryoku.Audio.sink.audio : null
            readonly property real level: sink ? Number(sink.volume) || 0 : 0
            readonly property bool muted: sink ? sink.muted === true : false
            on: root.lit("volume")
            icon: muted ? "volume_off" : level > 0.5 ? "volume_up" : level > 0 ? "volume_down" : "volume_mute"
            ink: muted ? EnInk.fg3 : EnInk.fg2
            onActivated: root.asked("music", "volume")
            onSecondary: if (sink) sink.muted = !muted
            onWheeled: steps => {
                if (sink)
                    sink.volume = Math.max(0, Math.min(Math.max(1, level), level + steps * Ryoku.Audio.volumeStep / 100));
            }
        }
        EnSign {
            id: bluetooth
            objectName: "seña-bluetooth"
            readonly property bool has: Prefs.s.showBluetooth && Ryoku.BluetoothPower.available === true
            visible: has && root.tight < 4
            on: root.lit("bluetooth")
            icon: !Ryoku.Toggles.btOn ? "bluetooth_disabled" : Array.from(Ryoku.BluetoothPower.devices || []).some(d => d.connected) ? "bluetooth_connected" : "bluetooth"
            ink: Ryoku.Toggles.btOn ? EnInk.fg2 : EnInk.fg3
            onActivated: root.asked("net", "bluetooth")
            onSecondary: Ryoku.Toggles.toggleBt()
        }
        EnSign {
            id: net
            objectName: "seña-red"
            readonly property bool wired: Ryoku.Network.kind === "ethernet" || Ryoku.Network.kind === "wired"
            readonly property real level: (Number(Ryoku.Network.level) || 0) * 100
            readonly property string name: wired ? "Cable" : Ryoku.Network.activeSsid || ""
            visible: Prefs.s.showNetwork
            on: root.lit("net")
            icon: wired ? "lan" : name === "" ? "wifi_off" : level > 66 ? "wifi" : level > 33 ? "wifi_2_bar" : "wifi_1_bar"
            ink: name === "" ? EnInk.amber : EnInk.sel
            onActivated: root.asked("net", "net")
            onSecondary: Bus.run("hub open network")
            words: EnText { id: ssid; visible: root.tight < 1; width: Math.min(140, implicitWidth); font.pixelSize: 12; text: net.name || "Sin conexión" }
        }
    }
    EnPane {
        id: post
        EnSign {
            id: bell
            objectName: "seña-avisos"
            // the ones that came since the last look
            readonly property int fresh: Array.from(Ryoku.Notifs.inbox || Ryoku.Notifs.history || []).filter(n => (Number((Ryoku.Notifs.arrivalMs || {})[n.id]) || 0) > Ryoku.Notifs.seenMs).length
            readonly property bool dnd: Ryoku.Toggles.dnd === true
            on: root.lit("notices")
            icon: dnd ? "notifications_off" : "notifications"
            ink: dnd ? EnInk.fg3 : fresh > 0 ? EnInk.sel : EnInk.fg2
            onActivated: root.asked("notices", "notices")
            onSecondary: Ryoku.Toggles.toggleDnd()
            words: Word { id: count; objectName: "pendientes"; visible: bell.fresh > 0; text: bell.fresh > 99 ? "99+" : bell.fresh }
        }
    }
    EnPane {
        id: door
        visible: Prefs.s.showWalls || Prefs.s.showPower
        // the right button puts any of them
        EnSign { id: walls; objectName: "seña-fondos"; visible: Prefs.s.showWalls; on: root.lit("walls"); icon: "wallpaper"; onActivated: root.asked("walls", "walls"); onSecondary: Quickshell.execDetached(["ryogami", "wallpaper", "random"]) }
        EnSign { id: power; visible: Prefs.s.showPower; objectName: "seña-encendido"; on: root.lit("power"); icon: "power_settings_new"; onActivated: root.asked("power", "power") }
    }
}
