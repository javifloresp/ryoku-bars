import QtQuick
import Quickshell
import shell.services as Ryoku
import Ryoku.Ui.Singletons
import Lithic
import "WeatherGlyph.js" as WeatherGlyph

// The frame with its panes, the lattice between them and the window that opens
// below, without the surfaces that carry them.
Item {
    id: root
    property string screenName: ""
    property real screenHeight: 1440

    readonly property alias rail: rail
    readonly property alias sheet: sheet
    readonly property alias clockPane: clockPane

    property string popup: ""
    property bool shown: false
    // the module that opened the window; the clock when it has none
    property Item origin: null
    property bool morph: false
    readonly property real tallest: Math.min(screenHeight - 140, 760)
    // the height the surface needs: the bar alone, or room for a window
    readonly property real need: popup === "" ? 46 : tallest + 100
    readonly property bool roomy: height >= need - 1

    readonly property var words: ({ music: musicPane, calendar: null, sys: cpuPane, ai: aiPane, notifs: bellKey, tsuba: tsubaPane, find: null })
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
    onFindingChanged: if (!finding) SjFind.left(root.screenName)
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
    Timer { id: gone; interval: Prefs.ms(420) + 30; onTriggered: { root.popup = ""; root.morph = false; } }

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
        SjFind.sign(root.screenName, root);
        AudioWatch.users += 1;
        ClaudeUsage.users += 1;
        Disks.users += 1;
    }
    Component.onDestruction: {
        Ryoku.Sysinfo.setActive(root, false);
        Ryoku.StatsFeed.setActive(root, false);
        if (SjFind.boards[root.screenName] === root)
            SjFind.sign(root.screenName, null);
        AudioWatch.users -= 1;
        ClaudeUsage.users -= 1;
        Disks.users -= 1;
    }



    Rectangle {
        id: rail
        x: 10
        y: 4
        width: parent.width - 20
        height: 38
        radius: 19
        color: Qt.alpha(SjInk.ground, 0.8)
        TapHandler { acceptedButtons: Qt.LeftButton | Qt.RightButton; onTapped: root.close() }
    }
    Lattice { x: leftRow.x + leftRow.width + 8; y: 8; width: Math.max(0, clockPane.x - x - 8); height: 30; visible: width > 26; flip: 0 }
    Lattice { x: clockPane.x + clockPane.width + 8; y: 8; width: Math.max(0, rightRow.x - x - 8); height: 30; visible: width > 26; flip: 1 }

    Row {
        id: leftRow
        x: rail.x + 4
        y: 8
        height: 30
        spacing: 4
        SjPane {
            first: true
            onActivated: { root.close(); Ryoku.ShellState.requestSurface("launcher", root.screenName); }
            onSecondary: { root.close(); Bus.run("hub open subshell-settings/item:shoji"); }
            SjText { anchors.verticalCenter: parent.verticalCenter; font.family: "Noto Sans CJK JP"; font.pixelSize: 14; font.weight: Font.Bold; color: SjInk.sel; text: "力" }
        }
        SjPane { passive: true; inset: 5; Spaces { screenName: root.screenName; anchors.verticalCenter: parent.verticalCenter } }
        SjPane {
            id: musicPane
            readonly property var player: Ryoku.Media.player
            readonly property string cover: player ? String(Ryoku.Music.coverFor(player) || "") : ""
            visible: Prefs.s.showMusic && Ryoku.Media.present
            inset: 6
            open: root.shown && root.popup === "music"
            onActivated: root.toggle("music", musicPane)
            onSecondary: Ryoku.Media.toggle()
            SjCover { anchors.verticalCenter: parent.verticalCenter; width: 22; height: 22; corner: 7; source: musicPane.cover }
            SjRead { most: 190; hot: musicPane.hot; tag: musicPane.player ? Ryoku.Theme.joinArtists(musicPane.player.trackArtists, musicPane.player.trackArtist) || musicPane.player.identity || "" : ""; value: musicPane.player ? musicPane.player.trackTitle || "Sin título" : "" }
        }
    }

    // the lit window in the middle: the time, the day and the weather
    Rectangle {
        id: clockPane
        readonly property bool hot: clockHover.hovered || root.shown && root.popup === "calendar"
        // in the middle of the screen, if the panes at each side leave room
        x: Math.round(Math.max(leftRow.x + leftRow.width + 8, Math.min(rightRow.x - 8 - width, (root.width - width) / 2)))
        y: 8
        width: face.implicitWidth + 32
        height: 30
        radius: 15
        gradient: Gradient {
            GradientStop { position: 0; color: SjInk.glow }
            GradientStop { position: 1; color: clockPane.hot ? SjInk.glow : SjInk.sel }
        }
        Row {
            id: face
            anchors.centerIn: parent
            spacing: 12
            SjText { anchors.verticalCenter: parent.verticalCenter; color: SjInk.inkOnSel; font.pixelSize: 18; font.weight: Font.Bold; font.features: { "tnum": 1 }; text: Qt.formatTime(clock.date, "HH:mm") }
            SjRead { ink: SjInk.inkOnSel; faint: SjInk.inkOnSel2; hot: false; tag: root.es.dayName(clock.date.getDay(), Locale.LongFormat); value: clock.date.getDate() + " " + root.es.monthName(clock.date.getMonth(), Locale.ShortFormat).replace(".", "") }
            Row {
                visible: Prefs.s.showWeather && Ryoku.Weather.available
                anchors.verticalCenter: parent.verticalCenter
                spacing: 5
                Glyph { anchors.verticalCenter: parent.verticalCenter; name: WeatherGlyph.name(Ryoku.Weather.current ? Ryoku.Weather.current.icon : ""); size: 17; ink: SjInk.inkOnSel }
                SjText { anchors.verticalCenter: parent.verticalCenter; color: SjInk.inkOnSel; font.pixelSize: 12; font.weight: Font.DemiBold; text: Ryoku.Weather.temp }
            }
        }
        HoverHandler { id: clockHover; cursorShape: Qt.PointingHandCursor }
        TapHandler { gesturePolicy: TapHandler.ReleaseWithinBounds; onTapped: root.toggle("calendar", clockPane) }
    }

    Row {
        id: rightRow
        x: rail.x + rail.width - 4 - width
        y: 8
        height: 30
        spacing: 4
        SjPane { visible: Prefs.s.showTray && Ryoku.Tray.items.length > 0; passive: true; inset: 4; TrayRow { anchors.verticalCenter: parent.verticalCenter } }
        SjPane {
            id: tsubaPane
            readonly property int waiting: TsubaAgents.waiting.length
            readonly property int working: TsubaAgents.working.length
            readonly property int finished: TsubaAgents.finished.length
            visible: Prefs.s.showTsuba && TsubaAgents.present
            open: root.shown && root.popup === "tsuba"
            onActivated: root.toggle("tsuba", tsubaPane)
            onSecondary: { root.close(); TsubaAgents.open(null); }
            SjMark { anchors.verticalCenter: parent.verticalCenter; idle: tsubaPane.waiting + tsubaPane.working + tsubaPane.finished === 0 }
            SjRead {
                tag: "Tsuba"
                hot: tsubaPane.hot
                alarm: tsubaPane.waiting > 0
                value: tsubaPane.waiting > 0 ? tsubaPane.waiting + (tsubaPane.waiting > 1 ? " te esperan" : " te espera")
                    : tsubaPane.working > 0 ? tsubaPane.working + (tsubaPane.working > 1 ? " trabajan" : " trabaja")
                    : tsubaPane.finished > 0 ? tsubaPane.finished + (tsubaPane.finished > 1 ? " listos" : " listo") : "En calma"
            }
        }
        SjPane {
            id: cpuPane
            visible: Prefs.s.showSystem
            open: root.shown && root.origin === cpuPane
            onActivated: root.toggle("sys", cpuPane)
            SjRead { tag: "Proc"; hot: cpuPane.hot; value: Math.round(Ryoku.Sysinfo.cpu * 100) + "%"; alarm: Ryoku.Sysinfo.cpu >= 0.9 }
        }
        SjPane {
            id: gpuPane
            visible: Prefs.s.showSystem && Prefs.s.showGpu && Ryoku.StatsFeed.gpuAvailable
            open: root.shown && root.origin === gpuPane
            onActivated: root.toggle("sys", gpuPane)
            SjRead { tag: "Gráf"; hot: gpuPane.hot; value: Math.round(Ryoku.StatsFeed.gpuPct) + "%"; alarm: Ryoku.StatsFeed.gpuPct >= 95 }
        }
        SjPane {
            id: diskPane
            visible: Prefs.s.showSystem && Prefs.s.showDisk && Disks.main !== null
            open: root.shown && root.origin === diskPane
            onActivated: root.toggle("sys", diskPane)
            SjRead { tag: "Disc"; hot: diskPane.hot; value: Disks.main ? Math.round(Disks.main.pct) + "%" : ""; alarm: Disks.main !== null && Disks.main.pct >= 90 }
        }
        SjPane {
            id: aiPane
            visible: Prefs.s.showAi && ClaudeUsage.session !== null
            open: root.shown && root.popup === "ai"
            onActivated: root.toggle("ai", aiPane)
            SjRead { tag: "Clau"; hot: aiPane.hot; value: ClaudeUsage.session ? Math.round(ClaudeUsage.session.pct) + "%" : ""; alarm: ClaudeUsage.session !== null && Number(ClaudeUsage.session.pct) >= ClaudeUsage.warn }
        }
        SjPane {
            objectName: "volumen"
            onActivated: if (root.sinkAudio) root.sinkAudio.muted = !root.muted
            onWheeled: steps => {
                if (root.sinkAudio)
                    root.sinkAudio.volume = Math.max(0, Math.min(Math.max(1, root.volume), root.volume + steps * Ryoku.Audio.volumeStep / 100));
            }
            Glyph { anchors.verticalCenter: parent.verticalCenter; name: root.muted ? "volume_off" : "volume_up"; size: 16; ink: root.muted ? SjInk.fg3 : SjInk.sel }
            SjText { anchors.verticalCenter: parent.verticalCenter; font.pixelSize: 12; font.weight: Font.DemiBold; font.features: { "tnum": 1 }; text: Math.round(root.volume * 100) + "%" }
        }
        SjPane {
            last: true
            passive: true
            inset: 5
            gap: 0
            SjKey { visible: Prefs.s.showNetwork; anchors.verticalCenter: parent.verticalCenter; icon: Ryoku.Network.kind === "ethernet" ? "lan" : Ryoku.Network.kind === "wifi" ? "wifi" : "wifi_off"; alarm: icon === "wifi_off"; onActivated: { root.close(); Bus.run("hub open network"); } }
            SjKey { visible: Prefs.s.showBluetooth && Ryoku.BluetoothPower.available; anchors.verticalCenter: parent.verticalCenter; faint: !Ryoku.Toggles.btOn; icon: !Ryoku.Toggles.btOn ? "bluetooth_disabled" : Ryoku.BluetoothPower.devices.some(d => d.connected) ? "bluetooth_connected" : "bluetooth"; onActivated: { root.close(); Bus.run("hub open bluetooth"); } }
            SjKey { visible: Prefs.s.showUpdates && Ryoku.Updates.ryokuAvailable; anchors.verticalCenter: parent.verticalCenter; lit: true; icon: "system_update_alt"; onActivated: { root.close(); Bus.run("hub open updates"); } }
            SjKey { id: bellKey; anchors.verticalCenter: parent.verticalCenter; lit: root.unread > 0; value: root.unread > 0 ? String(root.unread) : ""; icon: Ryoku.Toggles.dnd ? "notifications_off" : "notifications"; open: root.shown && root.popup === "notifs"; onActivated: root.toggle("notifs", bellKey); onSecondary: Ryoku.Toggles.toggleDnd() }
        }
    }

    SjWindow {
        id: sheet
        readonly property var pages: ({ music: musicPanel, calendar: calendarPanel, ai: aiPanel, sys: sysPanel, notifs: notifPanel, tsuba: tsubaPanel, find: finder })
        readonly property Item body: pages[root.popup] || musicPanel
        readonly property real middle: root.origin ? root.origin.mapToItem(root, root.origin.width / 2, 0).x : root.width / 2
        property real tall: Math.min(root.tallest, body.implicitHeight)
        // it waits for the surface to have room
        shown: root.shown && root.roomy
        visible: root.popup !== ""
        x: Math.round(Math.max(rail.x, Math.min(rail.x + rail.width - width, middle - width / 2)))
        y: 48
        width: root.popup === "find" ? 580 : 440
        height: tall + 36
        Behavior on x { enabled: root.morph; NumberAnimation { duration: Prefs.ms(320); easing.type: Easing.OutCubic } }
        Behavior on width { enabled: root.morph; NumberAnimation { duration: Prefs.ms(320); easing.type: Easing.OutCubic } }
        Behavior on tall { enabled: root.morph; NumberAnimation { duration: Prefs.ms(320); easing.type: Easing.OutCubic } }
        Flickable {
            id: scroll
            property real shift: 0
            x: 20
            y: 18
            width: parent.width - 40
            height: parent.height - 36
            contentHeight: sheet.body.implicitHeight
            interactive: contentHeight > height + 1
            boundsBehavior: Flickable.StopAtBounds
            clip: true
            opacity: 1 - shift
            NumberAnimation { id: rise; target: scroll; property: "shift"; from: root.morph ? 1 : 0; to: 0; duration: Prefs.ms(300); easing.type: Easing.OutCubic }
            MusicPanel { id: musicPanel; width: 400; visible: root.popup === "music" }
            CalendarPanel { id: calendarPanel; width: 400; visible: root.popup === "calendar" }
            AiPanel { id: aiPanel; width: 400; visible: root.popup === "ai" }
            SysPanel { id: sysPanel; width: 400; visible: root.popup === "sys" }
            NotifPanel { id: notifPanel; width: 400; visible: root.popup === "notifs"; onDone: root.close() }
            TsubaPanel { id: tsubaPanel; width: 400; visible: root.popup === "tsuba"; onDone: root.close() }
            Finder { id: finder; width: 540; height: implicitHeight; visible: root.popup === "find" }
        }
    }
}
