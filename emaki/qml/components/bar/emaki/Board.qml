import QtQuick
import Quickshell
import shell.services as Ryoku
import Ryoku.Ui.Singletons

// The sheet with everything written on it, without the surfaces that carry it.
Item {
    id: root
    property string screenName: ""
    property real screenHeight: 1440

    readonly property alias strip: strip
    readonly property alias clockFace: clockFace
    readonly property alias sheet: sheet

    property string popup: ""
    property bool shown: false
    // the word the window hangs from; the clock when it has none
    property Item origin: null
    property bool morph: false
    readonly property real tallest: Math.min(screenHeight - 170, 900)
    // the height the surface needs: the strip with its sparks, or room for a window
    readonly property real need: popup === "" ? 110 : 50 + tallest + 90
    readonly property bool roomy: height >= need - 1

    readonly property var words: ({ music: musicWord, calendar: null, sys: cpuWord, ai: aiWord, notifs: bellWord, tsuba: tsubaWord, find: null })
    function toggle(key, from) {
        if (root.words[key] === undefined)
            return;
        const at = from || root.words[key];
        if (root.shown && root.popup === key && (!from || from === root.origin)) {
            root.close();
            return;
        }
        gone.stop();
        root.morph = root.popup !== "";
        root.origin = at && at.visible ? at : null;
        root.popup = key;
        root.shown = true;
        rise.restart();
    }
    // the launcher's page takes the keyboard
    readonly property bool finding: root.shown && root.popup === "find"
    onFindingChanged: if (!finding) EmFind.left(root.screenName)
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
        EmFind.sign(root.screenName, root);
        AudioWatch.users += 1;
        ClaudeUsage.users += 1;
        Disks.users += 1;
    }
    Component.onDestruction: {
        Ryoku.Sysinfo.setActive(root, false);
        Ryoku.StatsFeed.setActive(root, false);
        if (EmFind.boards[root.screenName] === root)
            EmFind.sign(root.screenName, null);
        AudioWatch.users -= 1;
        ClaudeUsage.users -= 1;
        Disks.users -= 1;
    }

    // as wide as what is written on it, the clock in the middle, unless it is asked
    // to reach both sides
    property real sheetWidth: Prefs.s.wide ? width + 80 : Math.min(width - 24, 2 * (Math.max(leftRow.width, rightRow.width) + 26 + clockFace.width / 2 + 34))
    Behavior on sheetWidth { NumberAnimation { duration: Prefs.ms(420); easing.type: Easing.OutCubic } }
    readonly property real edge: Prefs.s.wide ? 0 : (width - sheetWidth) / 2

    Paper {
        width: parent.width
        height: Math.min(parent.height, Math.max(110, 30 + windowTall + 76))
        stripWidth: root.sheetWidth
        windowX: sheet.x + sheet.width / 2
        windowWidth: sheet.width + 24
        windowTall: sheet.come * (sheet.tall + 28)
    }

    Item {
        id: strip
        x: root.edge
        width: parent.width - 2 * x
        height: 42
        // a press on the paper, outside a word, closes the window
        TapHandler { acceptedButtons: Qt.LeftButton | Qt.RightButton; onTapped: root.close() }
    }

    Row {
        id: leftRow
        x: root.edge + 26
        y: 4
        height: 32
        spacing: 20
        Rectangle {
            anchors.verticalCenter: parent.verticalCenter
            width: 26
            height: 26
            radius: 3
            color: "transparent"
            border.width: 1.5
            border.color: EmInk.seal
            opacity: sealHover.hovered ? 1 : 0.85
            EmKanji { anchors.centerIn: parent; text: "力"; color: EmInk.seal; font.pixelSize: 16 }
            HoverHandler { id: sealHover; cursorShape: Qt.PointingHandCursor }
            TapHandler { gesturePolicy: TapHandler.ReleaseWithinBounds; onTapped: { root.close(); Ryoku.ShellState.requestSurface("launcher", root.screenName); } }
            TapHandler { gesturePolicy: TapHandler.ReleaseWithinBounds; acceptedButtons: Qt.RightButton; onTapped: { root.close(); Bus.run("hub open subshell-settings/item:emaki"); } }
        }
        Numerals { screenName: root.screenName }
        EmWord {
            id: musicWord
            readonly property var player: Ryoku.Media.player
            visible: Prefs.s.showMusic && Ryoku.Media.present
            kanji: "曲"
            most: 200
            tag: player ? Ryoku.Theme.joinArtists(player.trackArtists, player.trackArtist) || player.identity || "" : ""
            value: player ? player.trackTitle || "Sin título" : ""
            open: root.shown && root.popup === "music"
            onActivated: root.toggle("music", musicWord)
            onSecondary: Ryoku.Media.toggle()
        }
        EmWord {
            id: tsubaWord
            readonly property int waiting: TsubaAgents.waiting.length
            readonly property int working: TsubaAgents.working.length
            readonly property int finished: TsubaAgents.finished.length
            visible: Prefs.s.showTsuba && TsubaAgents.present
            kanji: "鍔"
            tag: "Tsuba"
            alarm: waiting > 0
            value: waiting > 0 ? waiting + (waiting > 1 ? " te esperan" : " te espera")
                : working > 0 ? working + (working > 1 ? " trabajan" : " trabaja")
                : finished > 0 ? finished + (finished > 1 ? " listos" : " listo") : "En calma"
            open: root.shown && root.popup === "tsuba"
            onActivated: root.toggle("tsuba", tsubaWord)
            onSecondary: { root.close(); TsubaAgents.open(null); }
        }
    }

    Item {
        id: clockFace
        x: Math.round((parent.width - width) / 2)
        y: -4
        width: 48
        height: 48
        Enso { anchors.fill: parent; opacity: 0.72 }
        EmText { anchors.centerIn: parent; font.pixelSize: 11; font.features: { "tnum": 1 }; elide: Text.ElideNone; text: Qt.formatTime(clock.date, "HH:mm") }
        HoverHandler { cursorShape: Qt.PointingHandCursor }
        TapHandler { gesturePolicy: TapHandler.ReleaseWithinBounds; onTapped: root.toggle("calendar") }
    }
    // the day and the date stand at each side of the clock, if there is room
    EmTag { id: dayTag; visible: x > leftRow.x + leftRow.width + 16; x: clockFace.x - 18 - width; y: 4; height: 32; verticalAlignment: Text.AlignVCenter; font.letterSpacing: 2.5; text: root.es.dayName(clock.date.getDay(), Locale.LongFormat) }
    EmTag { id: dateTag; visible: x + width < rightRow.x - 16; x: clockFace.x + clockFace.width + 20; y: 4; height: 32; verticalAlignment: Text.AlignVCenter; font.letterSpacing: 2.5; text: clock.date.getDate() + " " + root.es.monthName(clock.date.getMonth(), Locale.ShortFormat).replace(".", "") }

    Row {
        id: rightRow
        x: parent.width - width - root.edge - 26
        y: 4
        height: 32
        spacing: 17
        TrayRow { visible: Prefs.s.showTray && Ryoku.Tray.items.length > 0; anchors.verticalCenter: parent.verticalCenter }
        EmWord {
            id: cpuWord
            visible: Prefs.s.showSystem
            kanji: "算"
            tag: "Procesador"
            value: Math.round(Ryoku.Sysinfo.cpu * 100) + " %"
            alarm: Ryoku.Sysinfo.cpu >= 0.9
            open: root.shown && root.origin === cpuWord
            onActivated: root.toggle("sys", cpuWord)
        }
        EmWord {
            id: gpuWord
            visible: Prefs.s.showSystem && Prefs.s.showGpu && Ryoku.StatsFeed.gpuAvailable
            kanji: "画"
            tag: "Gráfica"
            value: Math.round(Ryoku.StatsFeed.gpuPct) + " %"
            alarm: Ryoku.StatsFeed.gpuPct >= 95
            open: root.shown && root.origin === gpuWord
            onActivated: root.toggle("sys", gpuWord)
        }
        EmWord {
            id: diskWord
            visible: Prefs.s.showSystem && Prefs.s.showDisk && Disks.main !== null
            kanji: "蔵"
            tag: "Disco"
            value: Disks.main ? Math.round(Disks.main.pct) + " %" : ""
            alarm: Disks.main !== null && Disks.main.pct >= 90
            open: root.shown && root.origin === diskWord
            onActivated: root.toggle("sys", diskWord)
        }
        EmWord {
            id: aiWord
            visible: Prefs.s.showAi && ClaudeUsage.session !== null
            kanji: "智"
            tag: "Claude"
            value: ClaudeUsage.session ? Math.round(ClaudeUsage.session.pct) + " %" : ""
            alarm: ClaudeUsage.session !== null && Number(ClaudeUsage.session.pct) >= ClaudeUsage.warn
            open: root.shown && root.popup === "ai"
            onActivated: root.toggle("ai", aiWord)
        }
        EmWord {
            id: volumeWord
            kanji: root.muted ? "黙" : "音"
            tag: root.muted ? "Mudo" : "Volumen"
            value: Math.round(root.volume * 100) + " %"
            onActivated: if (root.sinkAudio) root.sinkAudio.muted = !root.muted
            onWheeled: steps => {
                if (root.sinkAudio)
                    root.sinkAudio.volume = Math.max(0, Math.min(Math.max(1, root.volume), root.volume + steps * Ryoku.Audio.volumeStep / 100));
            }
        }
        EmWord {
            id: skyWord
            visible: Prefs.s.showWeather && Ryoku.Weather.available
            kanji: "空"
            tag: "Clima"
            value: Ryoku.Weather.temp
            open: root.shown && root.origin === skyWord
            onActivated: root.toggle("calendar", skyWord)
        }
        EmWord {
            visible: Prefs.s.showNetwork
            kanji: "網"
            tag: "Red"
            value: Ryoku.Network.kind === "ethernet" ? "Cable" : Ryoku.Network.kind === "wifi" ? Math.round(Ryoku.Network.level * 100) + " %" : "Sin red"
            alarm: Ryoku.Network.kind !== "ethernet" && Ryoku.Network.kind !== "wifi"
            onActivated: { root.close(); Bus.run("hub open network"); }
        }
        EmWord {
            readonly property int linked: Ryoku.BluetoothPower.devices.filter(d => d.connected).length
            visible: Prefs.s.showBluetooth && Ryoku.BluetoothPower.available
            kanji: "歯"
            tag: "Bluetooth"
            value: !Ryoku.Toggles.btOn ? "Apagado" : linked > 0 ? linked + (linked > 1 ? " unidos" : " unido") : "Libre"
            onActivated: { root.close(); Bus.run("hub open bluetooth"); }
        }
        EmWord {
            visible: Prefs.s.showUpdates && Ryoku.Updates.ryokuAvailable
            kanji: "新"
            tag: "Ryoku"
            value: Ryoku.Updates.ryokuPending > 1 ? Ryoku.Updates.ryokuPending + " nuevas" : "1 nueva"
            onActivated: { root.close(); Bus.run("hub open updates"); }
        }
        EmWord {
            id: bellWord
            kanji: "報"
            tag: Ryoku.Toggles.dnd ? "En silencio" : "Avisos"
            value: root.unread > 0 ? root.unread + (root.unread > 1 ? " nuevos" : " nuevo") : "Al día"
            open: root.shown && root.popup === "notifs"
            onActivated: root.toggle("notifs", bellWord)
            onSecondary: Ryoku.Toggles.toggleDnd()
        }
    }

    Item {
        id: sheet
        readonly property var pages: ({
            music: { body: musicPanel, kanji: "曲", name: "Música", width: 460 },
            calendar: { body: calendarPanel, kanji: "暦", name: "Calendario", width: 460 },
            ai: { body: aiPanel, kanji: "智", name: "Claude", width: 460 },
            sys: { body: sysPanel, kanji: "機", name: "Sistema", width: 500 },
            notifs: { body: notifPanel, kanji: "報", name: "Avisos", width: 500 },
            tsuba: { body: tsubaPanel, kanji: "鍔", name: "Tsuba", width: 460 },
            find: { body: finder, kanji: "探", name: "Buscar", width: 920 }
        })
        readonly property var now: pages[root.popup] || pages.music
        readonly property real middle: root.origin ? root.origin.parent.x + root.origin.x + root.origin.width / 2 : root.width / 2
        property real tall: Math.min(root.tallest, now.body.implicitHeight + 46)
        // 0 rolled up, 1 all the way down; it waits for the surface to have room
        property real come: root.shown && root.roomy ? 1 : 0
        visible: root.popup !== ""
        x: Math.round(Math.max(root.edge + 20, Math.min(root.width - root.edge - width - 20, middle - width / 2)))
        y: 50
        width: now.width
        height: Math.max(0, come * (tall + 8))

        Behavior on come { NumberAnimation { duration: Prefs.ms(root.shown ? 420 : 300); easing.type: root.shown ? Easing.OutCubic : Easing.InCubic } }
        Behavior on x { enabled: root.morph; NumberAnimation { duration: Prefs.ms(320); easing.type: Easing.OutCubic } }
        Behavior on width { enabled: root.morph; NumberAnimation { duration: Prefs.ms(320); easing.type: Easing.OutCubic } }
        Behavior on tall { enabled: root.morph; NumberAnimation { duration: Prefs.ms(320); easing.type: Easing.OutCubic } }

        Item {
            anchors.fill: parent
            clip: true
            opacity: Math.max(0, sheet.come * 2 - 1)
            // the title, written down the side
            Column {
                x: 22
                y: 18
                width: 30
                spacing: 12
                EmKanji { anchors.horizontalCenter: parent.horizontalCenter; font.pixelSize: 29; text: sheet.now.kanji }
                Item {
                    anchors.horizontalCenter: parent.horizontalCenter
                    width: side.implicitHeight
                    height: side.implicitWidth
                    EmTag { id: side; anchors.centerIn: parent; rotation: 90; font.letterSpacing: 3; elide: Text.ElideNone; text: sheet.now.name }
                }
                Rectangle { anchors.horizontalCenter: parent.horizontalCenter; width: 1; height: 34; color: EmInk.soft; opacity: 0.6 }
            }
            Flickable {
                id: scroll
                property real shift: 0
                x: 76
                y: 20
                width: parent.width - 76 - 28
                height: parent.height - 34
                contentHeight: sheet.now.body.implicitHeight
                interactive: contentHeight > sheet.tall
                boundsBehavior: Flickable.StopAtBounds
                clip: true
                opacity: 1 - shift
                NumberAnimation { id: rise; target: scroll; property: "shift"; from: 1; to: 0; duration: Prefs.ms(300); easing.type: Easing.OutCubic }
                MusicPanel { id: musicPanel; width: scroll.width; visible: root.popup === "music" }
                CalendarPanel { id: calendarPanel; width: scroll.width; visible: root.popup === "calendar" }
                AiPanel { id: aiPanel; width: scroll.width; visible: root.popup === "ai" }
                SysPanel { id: sysPanel; width: scroll.width; visible: root.popup === "sys" }
                NotifPanel { id: notifPanel; width: scroll.width; visible: root.popup === "notifs"; onDone: root.close() }
                Finder { id: finder; width: scroll.width; height: implicitHeight; visible: root.popup === "find" }
                TsubaPanel { id: tsubaPanel; width: scroll.width; visible: root.popup === "tsuba"; onDone: root.close() }
            }
        }
    }
}
