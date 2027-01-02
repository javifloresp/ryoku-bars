import QtQuick
import QtQuick.Shapes
import Quickshell
import Quickshell.Widgets
import shell.services as Ryoku
import Ryoku.Ui.Singletons

// The bar and the window that comes out of it, without the surfaces that carry
// them. It is as tall as the screen.
Item {
    id: root
    property string screenName: ""
    readonly property alias bar: bar
    readonly property Item box: sheet.box
    readonly property real border: Prefs.s.border

    property string popup: ""
    property bool shown: false
    property bool morph: false
    property Item origin: null
    // the surface is always this wide: a surface that changes size stutters
    readonly property real need: bar.width + 420
    signal opened()
    // another side of the frame is asked for
    signal asked(string side)
    property bool centerOpen: false
    property bool tuneOpen: false
    property bool exitOpen: false
    property bool perfOpen: false

    readonly property var keys: ({ calendar: clockKey, sound: soundKey, net: netKey, bt: btKey, notifs: bellKey, ai: aiKey, tsuba: tsubaKey })
    function toggle(key) {
        const at = root.keys[key];
        if (!at)
            return;
        if (root.popup === key && !gone.running) {
            root.close();
            return;
        }
        gone.stop();
        root.opened();
        root.morph = root.popup !== "";
        root.origin = at.visible ? at : clockKey;
        root.popup = key;
        // a moment to lay the page out before it moves
        if (root.morph) {
            root.shown = true;
            rise.restart();
        } else {
            ready.restart();
        }
    }
    function close() {
        if (root.popup === "" || gone.running)
            return;
        ready.stop();
        root.shown = false;
        gone.restart();
    }
    Timer { id: ready; interval: 24; onTriggered: root.shown = true }
    Timer { id: gone; interval: Prefs.ms(200) + 30; onTriggered: { root.popup = ""; root.morph = false; } }

    readonly property var sinkAudio: Ryoku.Audio.sink && Ryoku.Audio.sink.audio ? Ryoku.Audio.sink.audio : null
    readonly property real volume: sinkAudio ? Number(sinkAudio.volume) || 0 : 0
    readonly property bool muted: sinkAudio ? sinkAudio.muted === true : false

    SystemClock { id: clock; precision: SystemClock.Minutes }
    function follow() {
        Ryoku.Sysinfo.setActive(root, Prefs.s.showSystem);
        Ryoku.StatsFeed.setActive(root, Prefs.s.showSystem);
    }
    Connections { target: Prefs.s; function onShowSystemChanged() { root.follow(); } }
    Component.onCompleted: { root.follow(); ClaudeUsage.users += 1; }
    Component.onDestruction: {
        ClaudeUsage.users -= 1;
        Ryoku.Sysinfo.setActive(root, false);
        Ryoku.StatsFeed.setActive(root, false);
    }

    component Rule: Rectangle { anchors.horizontalCenter: parent.horizontalCenter; width: 22; height: 1; color: WkInk.lift }

    WkCorner { x: bar.width; y: root.border }
    WkCorner { x: bar.width; y: root.height - root.border - height; rotation: -90 }

    Sheet {
        id: sheet
        readonly property var pages: ({ calendar: calendarPanel, sound: soundPanel, net: netPanel, bt: btPanel, notifs: notifPanel, ai: aiPanel, tsuba: tsubaPanel })
        readonly property Item body: pages[root.popup] || calendarPanel
        x: bar.width
        height: root.height
        border: root.border
        shown: root.shown
        morph: root.morph
        wide: body.width + 40
        tall: Math.min(root.height - border * 2, body.implicitHeight + 36)
        middle: root.origin ? root.origin.mapToItem(root, 0, root.origin.height / 2).y : root.height / 2
        Flickable {
            id: scroll
            x: 20
            y: 18
            width: parent.width - 40
            height: parent.height - 36
            contentHeight: sheet.body.implicitHeight
            interactive: contentHeight > height + 1
            boundsBehavior: Flickable.StopAtBounds
            clip: true
            property real shift: 0
            opacity: 1 - shift
            transform: Translate { x: -14 * scroll.shift }
            NumberAnimation { id: rise; target: scroll; property: "shift"; from: 1; to: 0; duration: Prefs.ms(320); easing.type: Easing.BezierSpline; easing.bezierCurve: Prefs.arrive }
            CalendarPanel { id: calendarPanel; width: 340; visible: root.popup === "calendar" }
            SoundPanel { id: soundPanel; width: 340; visible: root.popup === "sound" }
            NetPanel { id: netPanel; width: 320; visible: root.popup === "net"; onDone: root.close() }
            BtPanel { id: btPanel; width: 320; visible: root.popup === "bt"; onDone: root.close() }
            NotifPanel { id: notifPanel; width: 360; visible: root.popup === "notifs"; onDone: root.close() }
            AiPanel { id: aiPanel; width: 340; visible: root.popup === "ai" }
            TsubaPanel { id: tsubaPanel; width: 340; visible: root.popup === "tsuba"; onDone: root.close() }
        }
    }

    Rectangle {
        id: bar
        width: Prefs.s.barWidth
        height: root.height
        color: WkInk.ground
        TapHandler { onTapped: root.close() }

        Rectangle { x: (parent.width - width) / 2; y: head.y + spaces.y - 2; width: 28; height: spaces.height + 4; radius: 14; color: WkInk.card }
        Column {
            id: head
            y: root.border + 4
            width: parent.width
            spacing: 6
            WkKey {
                anchors.horizontalCenter: parent.horizontalCenter
                onActivated: { root.close(); Ryoku.ShellState.requestSurface("launcher", root.screenName); }
                onSecondary: { root.close(); Bus.run("hub open subshell-settings/item:waku"); }
                // Ryoku's mark, 力, as an outline: no font is needed
                Shape {
                    anchors.fill: parent
                    preferredRendererType: Shape.CurveRenderer
                    ShapePath {
                        fillColor: WkInk.sel
                        strokeColor: "transparent"
                        PathSvg { path: "M7.81 0.8V4.68H2.1V7.55H7.7C7.35 10.79 6.04 14.59 1.47 16.9C2.16 17.41 3.22 18.51 3.68 19.2C9.01 16.31 10.4 11.56 10.7 7.55H15.51C15.24 12.74 14.87 15.17 14.31 15.73C14.04 15.98 13.81 16.06 13.42 16.06C12.88 16.06 11.8 16.06 10.63 15.96C11.17 16.77 11.57 18.04 11.61 18.87C12.77 18.91 13.96 18.91 14.72 18.78C15.62 18.64 16.24 18.39 16.88 17.56C17.74 16.5 18.11 13.55 18.48 5.97C18.52 5.6 18.53 4.68 18.53 4.68H10.8V0.8Z" }
                    }
                }
            }
            Spaces { id: spaces; anchors.horizontalCenter: parent.horizontalCenter; screenName: root.screenName }
            Rule { visible: apps.visible }
            Apps { id: apps; anchors.horizontalCenter: parent.horizontalCenter; visible: Prefs.s.showApps && names.length > 0; room: root.height - foot.height - 310 }
            // what plays: press it for the player, with the right button to pause
            WkKey {
                id: musicKey
                objectName: "musica"
                readonly property string cover: Ryoku.Media.player ? String(Ryoku.Music.coverFor(Ryoku.Media.player) || "") : ""
                anchors.horizontalCenter: parent.horizontalCenter
                visible: Prefs.s.showMusic && Ryoku.Media.present
                open: root.tuneOpen
                icon: art.status === Image.Ready ? "" : "music_note"
                onActivated: root.asked("music")
                onSecondary: Ryoku.Media.toggle()
                ClippingRectangle {
                    anchors.centerIn: parent
                    width: 24
                    height: 24
                    radius: 5
                    color: "transparent"
                    visible: art.status === Image.Ready
                    opacity: Ryoku.Media.playing ? 1 : 0.5
                    Image { id: art; anchors.fill: parent; source: musicKey.cover; sourceSize: Qt.size(64, 64); fillMode: Image.PreserveAspectCrop; asynchronous: true }
                }
            }
        }

        // the window you are in, written upwards in the room left between both ends
        Item {
            id: middle
            readonly property var win: Wm.focusedWindow
            readonly property real room: foot.y - head.y - head.height - 40
            y: head.y + head.height + 20
            width: parent.width
            height: Math.max(0, room)
            visible: Prefs.s.showTitle && room > 120
            Row {
                id: name
                anchors.centerIn: parent
                rotation: 90
                spacing: 8
                WkText { anchors.verticalCenter: parent.verticalCenter; width: Math.min(implicitWidth, middle.room - 10, 320); font.pixelSize: 12; font.weight: Font.DemiBold; color: WkInk.sel; text: middle.win ? middle.win.title || middle.win.appId || "" : "Escritorio" }
            }
        }

        Rectangle { visible: Prefs.s.showSystem; x: (parent.width - width) / 2; y: foot.y + cpuKey.y - 3; width: 42; height: memKey.y + memKey.height - cpuKey.y + 6; radius: 14; color: WkInk.card }
        Rectangle { id: aiPill; visible: aiKey.visible; x: (parent.width - width) / 2; y: foot.y + aiKey.y - 3; width: 42; height: (tsubaKey.visible ? tsubaKey.y + tsubaKey.height : aiKey.y + aiKey.height) - aiKey.y + 6; radius: 14; color: WkInk.card }
        // the signs of the machine share a pill
        Rectangle { x: (parent.width - width) / 2; y: foot.y + netKey.y - 4; width: 40; height: tuneKey.y + tuneKey.height - netKey.y + 8; radius: 14; color: WkInk.card }
        Column {
            id: foot
            y: root.height - root.border - 4 - height
            width: parent.width
            spacing: 4
            TrayRow { anchors.horizontalCenter: parent.horizontalCenter; visible: Prefs.s.showTray && Ryoku.Tray.items.length > 0 }
            // the machine
            WkMeter { id: cpuKey; objectName: "cpu"; anchors.horizontalCenter: parent.horizontalCenter; visible: Prefs.s.showSystem; open: root.perfOpen; icon: "memory"; part: Ryoku.Sysinfo.cpu; note: Ryoku.Sysinfo.hasTemp ? Math.round(Ryoku.Sysinfo.tempC) + "°" : ""; alarm: part >= 0.9 || Ryoku.Sysinfo.hasTemp && Ryoku.Sysinfo.tempC >= 88; onActivated: root.asked("perf") }
            WkMeter { anchors.horizontalCenter: parent.horizontalCenter; visible: Prefs.s.showSystem && Ryoku.StatsFeed.gpuAvailable; icon: "developer_board"; part: Ryoku.StatsFeed.gpuPct / 100; note: Ryoku.StatsFeed.gpuTempC > 0 ? Math.round(Ryoku.StatsFeed.gpuTempC) + "°" : ""; alarm: Ryoku.StatsFeed.gpuTempC >= 85; onActivated: root.asked("perf") }
            WkMeter { id: memKey; anchors.horizontalCenter: parent.horizontalCenter; visible: Prefs.s.showSystem; icon: "memory_alt"; part: Ryoku.Sysinfo.mem; alarm: part >= 0.9; onActivated: root.asked("perf") }
            Item { visible: Prefs.s.showSystem; width: 1; height: 8 }
            // Claude: how much of the plan is spent, and who works or waits for you
            WkMeter {
                id: aiKey
                anchors.horizontalCenter: parent.horizontalCenter
                visible: Prefs.s.showAi && ClaudeUsage.session !== null
                open: root.shown && root.popup === "ai"
                part: ClaudeUsage.session ? Number(ClaudeUsage.session.pct) / 100 : 0
                note: ClaudeUsage.session ? ({ "Semana": "sem", "Sesión": "ses" })[ClaudeUsage.session.nombre] || "" : ""
                alarm: ClaudeUsage.session !== null && Number(ClaudeUsage.session.pct) >= ClaudeUsage.warn
                onActivated: root.toggle("ai")
                // a spark of eight rays
                Repeater {
                    model: 4
                    Rectangle { required property int index; anchors.centerIn: parent; width: 1.8; height: 13; radius: 0.9; rotation: index * 45; antialiasing: true; color: WkInk.amber }
                }
            }
            WkKey {
                id: tsubaKey
                readonly property int calls: TsubaAgents.waiting.length
                readonly property int busy: TsubaAgents.working.length
                anchors.horizontalCenter: parent.horizontalCenter
                visible: Prefs.s.showTsuba && TsubaAgents.present
                height: 48
                open: root.shown && root.popup === "tsuba"
                onActivated: root.toggle("tsuba")
                onSecondary: { root.close(); TsubaAgents.open(null); }
                WkMark { anchors.horizontalCenter: parent.horizontalCenter; y: 0; idle: tsubaKey.calls + tsubaKey.busy + TsubaAgents.finished.length === 0 }
                Row {
                    y: 24
                    anchors.horizontalCenter: parent.horizontalCenter
                    spacing: 4
                    Rectangle { anchors.verticalCenter: parent.verticalCenter; width: 7; height: 7; radius: 3.5; color: tsubaKey.calls > 0 ? WkInk.amber : tsubaKey.busy > 0 ? WkInk.sel : WkInk.lift }
                    WkText { font.pixelSize: 11; font.weight: Font.DemiBold; color: tsubaKey.calls > 0 ? WkInk.amber : WkInk.fg; text: String(tsubaKey.calls || tsubaKey.busy) }
                }
            }
            Item { width: 1; height: 4 }
            WkKey {
                id: clockKey
                anchors.horizontalCenter: parent.horizontalCenter
                height: face.height + 12
                open: root.shown && root.popup === "calendar"
                onActivated: root.toggle("calendar")
                Column {
                    id: face
                    x: -8
                    y: -1
                    width: 36
                    WkText { width: 36; height: 19; horizontalAlignment: Text.AlignHCenter; font.pixelSize: 17; font.weight: Font.DemiBold; font.features: { "tnum": 1 }; text: { const h = clock.date.getHours(); return String(Prefs.s.clock24 ? h : h % 12 || 12).padStart(2, "0"); } }
                    WkText { width: 36; height: 19; horizontalAlignment: Text.AlignHCenter; font.pixelSize: 17; font.weight: Font.DemiBold; font.features: { "tnum": 1 }; text: String(clock.date.getMinutes()).padStart(2, "0") }
                    WkText { visible: !Prefs.s.clock24; width: 36; height: 15; horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignBottom; quiet: true; font.pixelSize: 11; font.weight: Font.DemiBold; text: clock.date.getHours() < 12 ? "AM" : "PM" }
                }
            }
            Item { width: 1; height: 6 }
            WkKey {
                id: netKey
                anchors.horizontalCenter: parent.horizontalCenter
                visible: Prefs.s.showNetwork
                open: root.shown && root.popup === "net"
                icon: Ryoku.Network.kind === "ethernet" ? "lan" : Ryoku.Network.kind !== "wifi" ? "wifi_off" : netPanel.bars(Ryoku.Network.level * 100)
                ink: icon === "wifi_off" ? WkInk.amber : WkInk.fg2
                onActivated: root.toggle("net")
                onSecondary: { root.close(); Bus.run("hub open network"); }
            }
            WkKey {
                id: btKey
                anchors.horizontalCenter: parent.horizontalCenter
                visible: Prefs.s.showBluetooth && Ryoku.BluetoothPower.available
                open: root.shown && root.popup === "bt"
                icon: !Ryoku.Toggles.btOn ? "bluetooth_disabled" : Ryoku.BluetoothPower.devices.some(d => d.connected) ? "bluetooth_connected" : "bluetooth"
                ink: Ryoku.Toggles.btOn ? WkInk.fg2 : WkInk.fg3
                onActivated: root.toggle("bt")
                onSecondary: Ryoku.Toggles.toggleBt()
            }
            WkKey {
                id: soundKey
                anchors.horizontalCenter: parent.horizontalCenter
                open: root.shown && root.popup === "sound"
                icon: root.muted ? "volume_off" : Send.away ? Send.place.icon : root.volume > 0.5 ? "volume_up" : root.volume > 0 ? "volume_down" : "volume_mute"
                ink: Send.failed ? WkInk.amber : root.muted ? WkInk.fg3 : Send.away ? WkInk.sel : WkInk.fg2
                onActivated: root.toggle("sound")
                onSecondary: if (root.sinkAudio) root.sinkAudio.muted = !root.muted
                onWheeled: steps => {
                    if (root.sinkAudio)
                        root.sinkAudio.volume = Math.max(0, Math.min(Math.max(1, root.volume), root.volume + steps * Ryoku.Audio.volumeStep / 100));
                }
            }
            WkKey {
                anchors.horizontalCenter: parent.horizontalCenter
                visible: Prefs.s.showBattery && Ryoku.Battery.present
                icon: Ryoku.Battery.charging ? "battery_charging_full" : Ryoku.Battery.pct > 85 ? "battery_full" : Ryoku.Battery.pct > 40 ? "battery_4_bar" : "battery_2_bar"
                ink: Ryoku.Battery.low ? WkInk.amber : WkInk.fg2
                value: String(Ryoku.Battery.pct)
                onActivated: { root.close(); Bus.run("hub open power"); }
            }
            WkKey { id: tuneKey; anchors.horizontalCenter: parent.horizontalCenter; open: root.centerOpen; icon: "tune"; onActivated: root.asked("center") }
            WkKey {
                id: bellKey
                anchors.horizontalCenter: parent.horizontalCenter
                open: root.shown && root.popup === "notifs"
                icon: Ryoku.Toggles.dnd ? "notifications_off" : "notifications"
                ink: Ryoku.Toggles.dnd ? WkInk.fg3 : Ryoku.Notifs.hasUnread ? WkInk.sel : WkInk.fg2
                onActivated: root.toggle("notifs")
                onSecondary: Ryoku.Toggles.toggleDnd()
            }
            WkKey { id: powerKey; anchors.horizontalCenter: parent.horizontalCenter; open: root.exitOpen; icon: "power_settings_new"; ink: WkInk.amber; onActivated: root.asked("power") }
        }
    }
}
