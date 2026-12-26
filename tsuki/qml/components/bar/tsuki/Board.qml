import QtQuick
import Quickshell
import shell.services as Ryoku
import Ryoku.Ui.Singletons
import Lithic
import "WeatherGlyph.js" as WeatherGlyph

// The hole and its islands, without the surfaces that carry them.
Item {
    id: root
    property string screenName: ""
    property real screenHeight: 1440

    readonly property alias leftIsles: leftIsles
    readonly property alias rightIsles: rightIsles
    readonly property alias disc: disc

    property string popup: ""
    property bool shown: false
    // the module that opened the window; the clock when it has none
    property Item origin: null
    property bool morph: false
    readonly property real tallest: Math.min(screenHeight - 190, 520)
    // the height the surface needs: the hole with its glow, or room for a window
    readonly property real need: popup === "" ? 110 : tallest + 150
    readonly property bool roomy: height >= need - 1

    readonly property var words: ({ music: musicOrb, calendar: null, sys: cpuOrb, ai: aiOrb, notifs: bellOrb, tsuba: tsubaOrb, find: null })
    function toggle(key, from) {
        if (root.words[key] === undefined)
            return;
        if (root.shown && root.popup === key) {
            root.close();
            return;
        }
        const at = from || root.words[key];
        gone.stop();
        root.morph = root.popup !== "";
        root.origin = at && at.visible ? at : null;
        root.popup = key;
        root.shown = true;
        rise.restart();
    }
    // the launcher's page takes the keyboard
    readonly property bool finding: root.shown && root.popup === "find"
    onFindingChanged: if (!finding) TsFind.left(root.screenName)
    function find() {
        if (!root.finding)
            root.toggle("find");
        finder.start();
    }
    function close() {
        if (!root.shown)
            return;
        root.shown = false;
        gone.restart();
    }
    Timer { id: gone; interval: Prefs.ms(300) + 30; onTriggered: { root.popup = ""; root.morph = false; } }

    readonly property var sinkAudio: Ryoku.Audio.sink && Ryoku.Audio.sink.audio ? Ryoku.Audio.sink.audio : null
    readonly property real volume: sinkAudio ? Number(sinkAudio.volume) || 0 : 0
    readonly property bool muted: sinkAudio ? sinkAudio.muted === true : false
    readonly property int unread: Ryoku.Notifs.hasUnread
        ? Math.max(1, Ryoku.Notifs.history.filter(n => (Ryoku.Notifs.arrivalMs[n.id] || 0) > Ryoku.Notifs.seenMs).length) : 0

    SystemClock { id: clock; precision: SystemClock.Minutes }
    readonly property var es: Qt.locale("es")

    function followFeeds() {
        Ryoku.Sysinfo.setActive(root, Prefs.s.showSystem || root.popup === "sys");
        Ryoku.StatsFeed.setActive(root, Prefs.s.showSystem && Prefs.s.showGpu || root.popup === "sys");
    }
    onPopupChanged: followFeeds()
    Connections {
        target: Prefs.s
        function onShowSystemChanged() { root.followFeeds(); }
        function onShowGpuChanged() { root.followFeeds(); }
    }
    Component.onCompleted: {
        followFeeds();
        TsFind.sign(root.screenName, root);
        AudioWatch.users += 1;
        ClaudeUsage.users += 1;
        Disks.users += 1;
    }
    Component.onDestruction: {
        Ryoku.Sysinfo.setActive(root, false);
        Ryoku.StatsFeed.setActive(root, false);
        if (TsFind.boards[root.screenName] === root)
            TsFind.sign(root.screenName, null);
        AudioWatch.users -= 1;
        ClaudeUsage.users -= 1;
        Disks.users -= 1;
    }


    Hole {
        // as wide as its disc, and no wider than the room between the islands
        readonly property real room: Math.min(root.width / 2 - leftIsles.x - leftIsles.width, rightIsles.x - root.width / 2)
        reach: Math.max(180, Math.min(400, room - disc.width / 2 + 60)) * (1 + 0.15 * disc.come)
        x: (root.width - width) / 2
        width: Math.min(root.width, 2 * (disc.width / 2 + reach * 1.1))
        height: Math.min(root.height, Math.max(110, disc.y + disc.height + 70))
        radius: disc.width / 2
        middle: disc.y + disc.height / 2
        open: disc.come
    }

    Row {
        id: leftIsles
        x: 10
        y: 5
        height: 34
        spacing: 6
        TsIsle {
            TsOrb {
                inset: 4
                onActivated: { root.close(); Ryoku.ShellState.requestSurface("launcher", root.screenName); }
                onSecondary: { root.close(); Bus.run("hub open subshell-settings/item:tsuki"); }
                TsText { font.family: "Noto Sans CJK JP"; font.pixelSize: 14; font.weight: Font.Bold; color: TsInk.sel; text: "力" }
            }
        }
        TsIsle { Spaces { screenName: root.screenName } }
        TsIsle {
            visible: Prefs.s.showMusic && Ryoku.Media.present
            TsOrb {
                id: musicOrb
                readonly property var player: Ryoku.Media.player
                most: 200
                value: player ? player.trackTitle || "Sin título" : ""
                open: root.shown && root.popup === "music"
                onActivated: root.toggle("music", musicOrb)
                onSecondary: Ryoku.Media.toggle()
                Glyph { name: Ryoku.Media.playing ? "graphic_eq" : "music_note"; size: 17; ink: TsInk.sel }
            }
        }
        TsIsle {
            visible: Prefs.s.showTsuba && TsubaAgents.present
            TsOrb {
                id: tsubaOrb
                readonly property int waiting: TsubaAgents.waiting.length
                readonly property int working: TsubaAgents.working.length
                readonly property int finished: TsubaAgents.finished.length
                alarm: waiting > 0
                value: waiting > 0 ? waiting + (waiting > 1 ? " te esperan" : " te espera")
                    : working > 0 ? String(working) : finished > 0 ? finished + (finished > 1 ? " listos" : " listo") : ""
                open: root.shown && root.popup === "tsuba"
                onActivated: root.toggle("tsuba", tsubaOrb)
                onSecondary: { root.close(); TsubaAgents.open(null); }
                TsMark { idle: tsubaOrb.waiting + tsubaOrb.working + tsubaOrb.finished === 0 }
            }
        }
    }

    Row {
        id: rightIsles
        x: parent.width - width - 10
        y: 5
        height: 34
        spacing: 6
        TsIsle { visible: Prefs.s.showTray && Ryoku.Tray.items.length > 0; TrayRow {} }
        TsIsle {
            visible: Prefs.s.showSystem || aiOrb.has
            TsOrb {
                id: cpuOrb
                visible: Prefs.s.showSystem
                value: Math.round(Ryoku.Sysinfo.cpu * 100) + "%"
                alarm: Ryoku.Sysinfo.cpu >= 0.9
                open: root.shown && root.origin === cpuOrb
                onActivated: root.toggle("sys", cpuOrb)
                TsGauge { icon: "memory"; part: Ryoku.Sysinfo.cpu; alarm: cpuOrb.alarm }
            }
            TsOrb {
                id: gpuOrb
                visible: Prefs.s.showSystem && Prefs.s.showGpu && Ryoku.StatsFeed.gpuAvailable
                value: Math.round(Ryoku.StatsFeed.gpuPct) + "%"
                alarm: Ryoku.StatsFeed.gpuPct >= 95
                open: root.shown && root.origin === gpuOrb
                onActivated: root.toggle("sys", gpuOrb)
                TsGauge { icon: "developer_board"; part: Ryoku.StatsFeed.gpuPct / 100; alarm: gpuOrb.alarm }
            }
            TsOrb {
                id: diskOrb
                visible: Prefs.s.showSystem && Prefs.s.showDisk && Disks.main !== null
                value: Disks.main ? Math.round(Disks.main.pct) + "%" : ""
                alarm: Disks.main !== null && Disks.main.pct >= 90
                open: root.shown && root.origin === diskOrb
                onActivated: root.toggle("sys", diskOrb)
                TsGauge { icon: "hard_drive"; part: Disks.main ? Disks.main.pct / 100 : 0; alarm: diskOrb.alarm }
            }
            TsOrb {
                id: aiOrb
                readonly property bool has: Prefs.s.showAi && ClaudeUsage.session !== null
                visible: has
                value: ClaudeUsage.session ? Math.round(ClaudeUsage.session.pct) + "%" : ""
                alarm: ClaudeUsage.session !== null && Number(ClaudeUsage.session.pct) >= ClaudeUsage.warn
                open: root.shown && root.popup === "ai"
                onActivated: root.toggle("ai", aiOrb)
                TsGauge { icon: "auto_awesome"; part: ClaudeUsage.session ? Number(ClaudeUsage.session.pct) / 100 : 0; alarm: aiOrb.alarm }
            }
        }
        TsIsle {
            visible: Prefs.s.showWeather && Ryoku.Weather.available
            TsOrb {
                id: skyOrb
                value: Ryoku.Weather.temp
                open: root.shown && root.origin === skyOrb
                onActivated: root.toggle("calendar", skyOrb)
                Glyph { name: WeatherGlyph.name(Ryoku.Weather.current ? Ryoku.Weather.current.icon : ""); size: 17; ink: TsInk.fg2 }
            }
        }
        TsIsle {
            TsOrb {
                id: volumeOrb
                objectName: "volumen"
                value: Math.round(root.volume * 100) + "%"
                onActivated: if (root.sinkAudio) root.sinkAudio.muted = !root.muted
                onWheeled: steps => {
                    if (root.sinkAudio)
                        root.sinkAudio.volume = Math.max(0, Math.min(Math.max(1, root.volume), root.volume + steps * Ryoku.Audio.volumeStep / 100));
                }
                Glyph { name: root.muted ? "volume_off" : "volume_up"; size: 17; ink: root.muted ? TsInk.fg3 : TsInk.fg2 }
            }
            TsOrb {
                visible: Prefs.s.showNetwork
                inset: 5
                onActivated: { root.close(); Bus.run("hub open network"); }
                Glyph { name: Ryoku.Network.kind === "ethernet" ? "lan" : Ryoku.Network.kind === "wifi" ? "wifi" : "wifi_off"; size: 17; ink: Ryoku.Network.kind === "ethernet" || Ryoku.Network.kind === "wifi" ? TsInk.fg2 : TsInk.amber }
            }
            TsOrb {
                visible: Prefs.s.showBluetooth && Ryoku.BluetoothPower.available
                inset: 5
                onActivated: { root.close(); Bus.run("hub open bluetooth"); }
                Glyph { name: !Ryoku.Toggles.btOn ? "bluetooth_disabled" : Ryoku.BluetoothPower.devices.some(d => d.connected) ? "bluetooth_connected" : "bluetooth"; size: 17; ink: Ryoku.Toggles.btOn ? TsInk.fg2 : TsInk.fg3 }
            }
        }
        TsIsle {
            TsOrb {
                visible: Prefs.s.showUpdates && Ryoku.Updates.ryokuAvailable
                inset: 5
                onActivated: { root.close(); Bus.run("hub open updates"); }
                Glyph { name: "system_update_alt"; size: 17; ink: TsInk.sel }
            }
            TsOrb {
                id: bellOrb
                inset: root.unread > 0 ? 8 : 5
                value: root.unread > 0 ? String(root.unread) : ""
                open: root.shown && root.popup === "notifs"
                onActivated: root.toggle("notifs", bellOrb)
                onSecondary: Ryoku.Toggles.toggleDnd()
                Glyph { name: Ryoku.Toggles.dnd ? "notifications_off" : "notifications"; size: 17; ink: root.unread > 0 ? TsInk.sel : TsInk.fg2 }
            }
        }
    }

    // the shadow of the hole: the clock lives in it, and every window
    Item {
        id: disc
        readonly property var pages: ({ music: musicPanel, calendar: calendarPanel, ai: aiPanel, sys: sysPanel, notifs: notifPanel, tsuba: tsubaPanel, find: finder })
        readonly property var body: pages[root.popup] || musicPanel
        property real wide: root.popup === "find" ? 480 : 380
        property real tall: Math.min(root.tallest, body.implicitHeight)
        // 0 the clock, 1 a window; it waits for the surface to have room
        property real come: root.shown && root.roomy ? 1 : 0
        // a circle around the page, whose corners are almost empty
        readonly property real full: Math.hypot(wide / 2 - 12, tall / 2 - 12) + 26
        readonly property real radius: 31 + (full - 31) * come
        readonly property real middle: 27 + (tall / 2 + 30 - 27) * come
        x: root.width / 2 - radius
        y: middle - radius
        width: radius * 2
        height: radius * 2
        Behavior on come { NumberAnimation { duration: Prefs.ms(root.shown ? 420 : 300); easing.type: root.shown ? Easing.OutCubic : Easing.InCubic } }
        Behavior on wide { enabled: root.morph; NumberAnimation { duration: Prefs.ms(320); easing.type: Easing.OutCubic } }
        Behavior on tall { enabled: root.morph; NumberAnimation { duration: Prefs.ms(320); easing.type: Easing.OutCubic } }

        TsText {
            anchors.centerIn: parent
            // a little up, clear of the light that crosses below
            anchors.verticalCenterOffset: -2
            visible: opacity > 0
            opacity: Math.max(0, 1 - disc.come * 3)
            font.pixelSize: 17
            font.weight: Font.DemiBold
            font.features: { "tnum": 1 }
            elide: Text.ElideNone
            text: Qt.formatTime(clock.date, "HH:mm")
        }
        HoverHandler { enabled: !root.shown; cursorShape: Qt.PointingHandCursor }
        TapHandler { enabled: !root.shown; gesturePolicy: TapHandler.ReleaseWithinBounds; onTapped: root.toggle("calendar") }

        Flickable {
            id: scroll
            property real shift: 0
            anchors.centerIn: parent
            visible: root.popup !== ""
            width: disc.wide
            height: disc.tall
            contentHeight: disc.body.implicitHeight
            interactive: contentHeight > disc.tall + 1
            boundsBehavior: Flickable.StopAtBounds
            clip: true
            scale: 0.86 + 0.14 * disc.come
            opacity: Math.max(0, disc.come * 2 - 1) * (1 - shift)
            NumberAnimation { id: rise; target: scroll; property: "shift"; from: 1; to: 0; duration: Prefs.ms(300); easing.type: Easing.OutCubic }
            MusicPanel { id: musicPanel; width: scroll.width; visible: root.popup === "music" }
            CalendarPanel { id: calendarPanel; width: scroll.width; visible: root.popup === "calendar" }
            AiPanel { id: aiPanel; width: scroll.width; visible: root.popup === "ai" }
            SysPanel { id: sysPanel; width: scroll.width; visible: root.popup === "sys" }
            NotifPanel { id: notifPanel; width: scroll.width; visible: root.popup === "notifs"; onDone: root.close() }
            TsubaPanel { id: tsubaPanel; width: scroll.width; visible: root.popup === "tsuba"; onDone: root.close() }
            Finder { id: finder; width: 480; height: implicitHeight; visible: root.popup === "find" }
        }
    }
}
