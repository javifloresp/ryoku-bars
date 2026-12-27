import QtQuick
import Quickshell
import shell.services as Ryoku
import Ryoku.Ui.Singletons
import Lithic
import "WeatherGlyph.js" as WeatherGlyph

// The bar and its windows, without the layer surface that carries them.
Item {
    id: root
    property string screenName: ""

    // for the surface's input mask
    readonly property alias plate: bar
    readonly property alias sheet: sheet
    readonly property real joint: body.joint
    readonly property alias scrim: scrim

    property string popup: ""
    property bool shown: false
    property Item origin: null
    // the window was already open, so it changes shape instead of unfolding
    property bool morph: false
    readonly property var chips: ({ music: musicChip, calendar: dateChip, sys: sysChip, ai: aiChip, notifs: bellChip, tsuba: tsubaChip, find: dateChip })

    function toggle(key) {
        const chip = root.chips[key];
        if (!chip || key === "find" && !KiFind.engine)
            return;
        if (root.popup === key && root.shown) {
            root.close();
            return;
        }
        closeTimer.stop();
        root.morph = root.popup !== "";
        root.origin = chip.visible ? chip : seal;
        root.popup = key;
        root.shown = true;
        rise.restart();
    }
    // the launcher's page takes the keyboard
    readonly property bool finding: root.shown && root.popup === "find"
    onFindingChanged: if (!finding) KiFind.left(root.screenName)
    function find() {
        if (!root.finding)
            root.toggle("find");
        finder.start();
    }
    function close() {
        if (!root.shown)
            return;
        root.shown = false;
        closeTimer.restart();
    }
    Timer {
        id: closeTimer
        interval: Prefs.ms(380) + 20
        onTriggered: { root.popup = ""; root.morph = false; }
    }

    function leftOf(chip) { return chip.parent.x + chip.x; }

    // ---- where each module stands ----
    readonly property var slots: Array.from(modules.children).filter(c => c.key !== undefined)
    readonly property var home: ({ left: ["workspaces", "music"], right: ["tray", "bluetooth", "updates", "tsuba", "claude", "system", "volume", "notices"] })
    // the saved order; a module it does not name goes back to its own side
    readonly property var order: {
        const all = root.home.left.concat(root.home.right), seen = [];
        const read = text => text.split(",").filter(k => all.includes(k) && !seen.includes(k) && seen.push(k));
        const saved = Prefs.s.leftOrder !== "" || Prefs.s.rightOrder !== "";
        const left = read(saved ? Prefs.s.leftOrder : root.home.left.join()), right = read(saved ? Prefs.s.rightOrder : root.home.right.join());
        return { left: left.concat(root.home.left.filter(k => !seen.includes(k))), right: right.concat(root.home.right.filter(k => !seen.includes(k))) };
    }
    property string held: ""
    // where the pointer wants the held module, in this item's coordinates: the bar
    // may widen while it is carried
    property real wantX: 0
    readonly property real heldX: Math.max(launcher.x + launcher.width, Math.min(sealEnd.x - heldWidth, wantX - bar.x))
    readonly property real heldWidth: { const s = root.slots.find(s => s.key === root.held); return s ? s.width : 0; }
    property var draft: null

    function shownOf(keys) { return keys.map(k => root.slots.find(s => s.key === k)).filter(s => s && s.has); }
    // room before a module, given its neighbour towards the end of the bar
    function gapOf(slot, neighbour) { return slot.ruled || neighbour && neighbour.ruled ? 17 : 2; }
    function spanOf(keys, end) {
        return root.shownOf(keys).reduce((sum, s, i, line) => sum + s.width + root.gapOf(s, line[i - 1]), end + 8);
    }
    function layOut(left, right) {
        const at = {}, rules = [];
        let x = launcher.x + launcher.width, last = null;
        for (const s of root.shownOf(left)) {
            const gap = root.gapOf(s, last);
            if (gap > 2)
                rules.push(x + 3);
            x += gap;
            at[s.key] = x;
            x += s.width;
            last = s;
        }
        x = sealEnd.x;
        last = null;
        for (const s of root.shownOf(right).reverse()) {
            const gap = root.gapOf(s, last);
            if (gap > 2)
                rules.push(x - 14);
            x -= gap + s.width;
            at[s.key] = x;
            last = s;
        }
        return { at: at, rules: rules };
    }
    readonly property var plan: layOut((draft || order).left, (draft || order).right)

    // moves the held module and opens its place; the others are read as if it
    // were not there, so the place does not flicker between two of them
    function carry(x) {
        root.wantX = x;
        const centre = root.heldX + root.heldWidth / 2;
        const rest = { left: root.draft.left.filter(k => k !== root.held), right: root.draft.right.filter(k => k !== root.held) };
        const at = root.layOut(rest.left, rest.right).at;
        const side = centre < bar.width / 2 ? "left" : "right";
        const next = root.shownOf(rest[side]).find(s => at[s.key] + s.width / 2 > centre);
        rest[side].splice(next ? rest[side].indexOf(next.key) : rest[side].length, 0, root.held);
        if (rest.left.join() !== root.draft.left.join() || rest.right.join() !== root.draft.right.join())
            root.draft = rest;
    }
    function drop(keep) {
        if (root.held === "")
            return;
        const kept = root.draft;
        if (keep)
            Prefs.arrange(kept.left.join(), kept.right.join());
        root.held = "";
        root.draft = null;
    }
    Connections {
        target: Prefs.s
        function onArrangingChanged() { root.close(); root.drop(false); }
    }

    readonly property var sinkAudio: Ryoku.Audio.sink && Ryoku.Audio.sink.audio ? Ryoku.Audio.sink.audio : null
    readonly property real volume: sinkAudio ? Number(sinkAudio.volume) || 0 : 0
    readonly property bool muted: sinkAudio ? sinkAudio.muted === true : false
    readonly property int unread: Ryoku.Notifs.hasUnread
        ? Math.max(1, Ryoku.Notifs.history.filter(n => (Ryoku.Notifs.arrivalMs[n.id] || 0) > Ryoku.Notifs.seenMs).length) : 0
    readonly property bool claudeHot: ClaudeUsage.session !== null && Number(ClaudeUsage.session.pct) >= ClaudeUsage.warn

    onUnreadChanged: {
        if (unread > lastUnread)
            ruler.run(root.leftOf(bellChip) + bellChip.width / 2);
        lastUnread = unread;
    }
    property int lastUnread: 0

    SystemClock { id: clock; precision: Prefs.s.showSeconds ? SystemClock.Seconds : SystemClock.Minutes }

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
        KiFind.sign(root.screenName, root);
        AudioWatch.users += 1;
        ClaudeUsage.users += 1;
        Disks.users += 1;
        arrival.start();
    }
    Component.onDestruction: {
        Ryoku.Sysinfo.setActive(root, false);
        Ryoku.StatsFeed.setActive(root, false);
        if (KiFind.boards[root.screenName] === root)
            KiFind.sign(root.screenName, null);
        AudioWatch.users -= 1;
        ClaudeUsage.users -= 1;
        Disks.users -= 1;
    }

    // the outline is ruled, the ticks are cut from left to right, the parts rise
    property real arrived: 0
    NumberAnimation { id: arrival; target: root; property: "arrived"; from: 0; to: 1; duration: Prefs.ms(1100) }
    function stage(from, to) {
        const t = Math.max(0, Math.min(1, (root.arrived - from) / (to - from)));
        return 1 - Math.pow(1 - t, 3);
    }

    MouseArea {
        id: scrim
        anchors.fill: parent
        enabled: root.shown
        acceptedButtons: Qt.AllButtons
        onPressed: root.close()
    }

    Item {
        id: bar
        readonly property real middle: 320
        readonly property real side: Math.max(root.spanOf((root.draft || root.order).left, launcher.width), root.spanOf((root.draft || root.order).right, sealEnd.width)) + 72
        width: Math.round(Math.min(root.width - 16, Math.max(Prefs.s.width, middle + 2 * side)) / 2) * 2
        height: body.strip + body.lift
        x: Math.round((root.width - width) / 2)
        y: Prefs.s.topGap
        Behavior on width {
            enabled: Prefs.s.arranging
            NumberAnimation { duration: Prefs.ms(320); easing.type: Easing.BezierSpline; easing.bezierCurve: Lithic.curveMove }
        }
        // a press on the bar outside a module closes the open window
        MouseArea { anchors.fill: parent; acceptedButtons: Qt.AllButtons; onPressed: root.close() }

        Plate {
            id: body
            anchors.fill: parent
            joint: (bar.width + bar.middle) / 2 + 2
            drawn: root.stage(0, 0.5)
            joined: root.stage(0, 0.6)
        }
        Ruler {
            id: ruler
            anchors.fill: parent
            joint: body.joint
            strip: body.strip
            lift: body.lift
            cutTo: root.stage(0.3, 0.9)
            lit: root.shown
            litFrom: root.origin ? root.leftOf(root.origin) : 0
            litTo: root.origin ? litFrom + root.origin.width : 0
            hot: {
                const out = [];
                if (sysChip.visible && sysChip.strained)
                    out.push({ from: root.leftOf(sysChip), to: root.leftOf(sysChip) + sysChip.width });
                if (aiChip.visible && root.claudeHot)
                    out.push({ from: root.leftOf(aiChip), to: root.leftOf(aiChip) + aiChip.width });
                return out;
            }
        }
        // where the song is, on the stretch under it
        Rectangle {
            visible: musicChip.visible && musicChip.part > 0
            x: root.leftOf(musicChip) + (musicChip.width - width) * musicChip.part
            y: bar.height - 3
            width: 24
            height: 3
            color: Lithic.gold
        }

        Row {
            id: middleRow
            anchors.horizontalCenter: parent.horizontalCenter
            y: 1
            height: 40
            spacing: 13
            opacity: root.stage(0.4, 0.9)
            transform: Translate { y: 8 * (1 - root.stage(0.4, 0.9)) }

            Chip {
                id: dateChip
                anchors.verticalCenter: parent.verticalCenter
                implicitHeight: 36
                inset: 10
                gap: 13
                hot: root.shown && root.popup === "calendar"
                onActivated: root.toggle("calendar")

                Row {
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 4
                    Text {
                        text: Qt.formatTime(clock.date, "HH:mm")
                        color: Lithic.fg
                        font.family: Lithic.font.sans
                        font.pixelSize: 28
                        font.weight: Font.Bold
                        font.features: { "tnum": 1 }
                        renderType: Text.NativeRendering
                    }
                    Text {
                        visible: Prefs.s.showSeconds
                        y: 6
                        text: Qt.formatTime(clock.date, "ss")
                        color: Lithic.goldInk
                        font.family: Lithic.font.mono
                        font.pixelSize: 10
                        renderType: Text.NativeRendering
                    }
                }
                Column {
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 3
                    Tag { ink: Lithic.fg2; text: Qt.locale("es").dayName(clock.date.getDay(), Locale.LongFormat) }
                    Tag { text: clock.date.getDate() + " " + Qt.locale("es").monthName(clock.date.getMonth(), Locale.ShortFormat).replace(".", "") }
                }
                Text {
                    visible: Prefs.gloss
                    anchors.verticalCenter: parent.verticalCenter
                    text: "日月火水木金土"[clock.date.getDay()]
                    color: Lithic.fg3
                    font.family: Ryoku.Theme.fontJp
                    font.pixelSize: 16
                }
                Divider { visible: weather.visible; anchors.verticalCenter: parent.verticalCenter }
                Row {
                    id: weather
                    visible: Prefs.s.showWeather && Ryoku.Weather.available
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 7
                    Glyph { anchors.verticalCenter: parent.verticalCenter; name: WeatherGlyph.name(Ryoku.Weather.current ? Ryoku.Weather.current.icon : ""); size: 20; ink: Lithic.fg2 }
                    Reading { tag: "Clima"; value: Ryoku.Weather.temp }
                }
            }
        }

        // the two ends stay; everything between them goes where its order says
        component Slot: Item {
            id: slot
            property string key: ""
            property bool has: true
            // stands between two upright rules
            property bool ruled: false
            readonly property bool held: root.held === key
            readonly property real far: Math.max(0, Math.min(1, x / Math.max(1, bar.width))) * 0.3
            readonly property real risen: root.stage(0.3 + far, 0.7 + far)
            visible: has
            // its module, after the plate below
            width: children.length > 1 ? children[1].width : 0
            y: 1 + body.lift
            height: 40
            z: held ? 2 : 0
            x: held ? root.heldX : root.plan.at[key] || 0
            opacity: risen
            transform: Translate { y: 8 * (1 - slot.risen) }
            CutRect {
                visible: Prefs.s.arranging
                y: 3
                width: slot.width
                height: 34
                cut: 5
                fill: slot.held ? Lithic.field : "transparent"
                strokeWidth: 1
                strokeColor: slot.held ? Lithic.gold : Lithic.vein
            }
            Behavior on x {
                enabled: Prefs.s.arranging && !slot.held
                NumberAnimation { duration: Prefs.ms(320); easing.type: Easing.BezierSpline; easing.bezierCurve: Lithic.curveMove }
            }
        }

        Repeater {
            model: root.plan.rules
            Divider {
                required property real modelData
                x: modelData
                y: 10 + body.lift
                opacity: root.stage(0.3, 0.8)
            }
        }

        Item {
            id: modules
            anchors.fill: parent
            enabled: !Prefs.s.arranging

            Item {
                id: launcher
                x: 8
                y: 1 + body.lift
                width: children[0].width
                height: 40
                opacity: root.stage(0.3, 0.7)
                Chip {
                    anchors.verticalCenter: parent.verticalCenter
                    inset: 11
                    onActivated: { root.close(); Ryoku.ShellState.requestSurface("launcher", root.screenName); }
                    onSecondary: { root.close(); Bus.run("hub open subshell-settings/item:kizami"); }
                    Text { text: "力"; color: Lithic.goldInk; font.family: Ryoku.Theme.fontJp; font.pixelSize: 16; font.weight: Font.Bold }
                }
            }
            Item {
                id: sealEnd
                x: bar.width - width - 8
                y: 1 + body.lift
                width: seal.width
                height: 40
                opacity: root.stage(0.6, 1)
                Chip {
                    id: seal
                    anchors.verticalCenter: parent.verticalCenter
                    inset: 4
                    onActivated: { root.close(); Bus.run("hub open subshell-settings/item:kizami"); }
                    CutRect {
                        width: 22
                        height: 22
                        cut: 3
                        strokeWidth: 1
                        strokeColor: Lithic.fg3
                        Text { anchors.centerIn: parent; text: "刻"; color: Lithic.fg2; font.family: Ryoku.Theme.fontJp; font.pixelSize: 12 }
                    }
                }
            }
            Slot {
                key: "workspaces"
                ruled: true
                Workspaces { anchors.verticalCenter: parent.verticalCenter; screenName: root.screenName }
            }
            Slot {
                key: "music"
                has: Prefs.s.showMusic && Ryoku.Media.present
                ruled: true
                Chip {
                    id: musicChip
                    readonly property var player: Ryoku.Media.player
                    property real part: 0
                    anchors.verticalCenter: parent.verticalCenter
                    implicitHeight: 36
                    gap: 10
                    hot: root.shown && root.popup === "music"
                    onActivated: root.toggle("music")
                    onSecondary: Ryoku.Media.toggle()
                    Timer {
                        interval: 2000
                        repeat: true
                        triggeredOnStart: true
                        running: musicChip.visible
                        onTriggered: {
                            const p = musicChip.player;
                            if (p && Ryoku.Media.playing)
                                p.positionChanged();
                            musicChip.part = p && p.lengthSupported && p.length > 0 ? Math.min(1, p.position / p.length) : 0;
                        }
                    }
                    Item {
                        width: 30
                        height: 30
                        Dither { anchors.fill: parent; anchors.margins: 3; cells: 24; source: musicChip.player ? String(Ryoku.Music.coverFor(musicChip.player) || "") : "" }
                        KiMarks { anchors.fill: parent; arm: 5 }
                    }
                    Column {
                        anchors.verticalCenter: parent.verticalCenter
                        width: 180
                        spacing: 2
                        Text {
                            width: parent.width
                            text: musicChip.player ? musicChip.player.trackTitle || "" : ""
                            color: Lithic.fg
                            opacity: Ryoku.Media.playing ? 1 : 0.6
                            font.family: Lithic.font.sans
                            font.pixelSize: 13
                            font.weight: Font.Medium
                            elide: Text.ElideRight
                            textFormat: Text.PlainText
                            renderType: Text.NativeRendering
                        }
                        Tag { width: parent.width; text: musicChip.player ? Ryoku.Theme.joinArtists(musicChip.player.trackArtists, musicChip.player.trackArtist) : "" }
                    }
                }
            }
            Slot {
                key: "tray"
                has: Prefs.s.showTray && Ryoku.Tray.items.length > 0
                ruled: true
                TrayRow { anchors.verticalCenter: parent.verticalCenter }
            }
            Slot {
                key: "bluetooth"
                has: Prefs.s.showBluetooth && Ryoku.BluetoothPower.available
                Chip {
                    readonly property int linked: Ryoku.BluetoothPower.devices.filter(d => d.connected).length
                    anchors.verticalCenter: parent.verticalCenter
                    onActivated: { root.close(); Bus.run("hub open bluetooth"); }
                    Glyph {
                        name: !Ryoku.Toggles.btOn ? "bluetooth_disabled" : parent.parent.linked > 0 ? "bluetooth_connected" : "bluetooth"
                        size: 17
                        ink: Ryoku.Toggles.btOn && parent.parent.linked > 0 ? Lithic.goldInk : Lithic.fg2
                    }
                }
            }
            Slot {
                key: "updates"
                has: Prefs.s.showUpdates && Ryoku.Updates.ryokuAvailable
                Chip {
                    anchors.verticalCenter: parent.verticalCenter
                    gap: 4
                    onActivated: { root.close(); Bus.run("hub open updates"); }
                    Glyph { name: "system_update_alt"; size: 17; ink: Lithic.goldInk }
                    Tag { visible: Ryoku.Updates.ryokuPending > 0; anchors.verticalCenter: parent.verticalCenter; ink: Lithic.goldInk; font.pixelSize: 10; text: String(Ryoku.Updates.ryokuPending) }
                }
            }
            Slot {
                key: "tsuba"
                has: Prefs.s.showTsuba && TsubaAgents.present
                ruled: true
                Chip {
                    id: tsubaChip
                    readonly property int waiting: TsubaAgents.waiting.length
                    anchors.verticalCenter: parent.verticalCenter
                    implicitHeight: 36
                    gap: 11
                    hot: root.shown && root.popup === "tsuba"
                    onActivated: root.toggle("tsuba")
                    onSecondary: { root.close(); TsubaAgents.open(null); }
                    TsubaMark { anchors.verticalCenter: parent.verticalCenter; idle: tsubaChip.waiting + TsubaAgents.working.length + TsubaAgents.finished.length === 0 }
                    CutRect {
                        visible: tsubaChip.waiting > 0
                        anchors.verticalCenter: parent.verticalCenter
                        width: call.width + 18
                        height: 24
                        cut: 4
                        fill: Lithic.gold
                        Text {
                            id: call
                            anchors.centerIn: parent
                            text: tsubaChip.waiting + (tsubaChip.waiting > 1 ? " te esperan" : " te espera")
                            color: Lithic.onGold
                            font.family: Lithic.font.sans
                            font.pixelSize: 13
                            font.weight: Font.DemiBold
                            renderType: Text.NativeRendering
                        }
                    }
                    Reading { visible: TsubaAgents.working.length > 0; tag: "Trabajan"; value: String(TsubaAgents.working.length) }
                    Reading { visible: TsubaAgents.finished.length > 0; tag: "Listos"; value: String(TsubaAgents.finished.length) }
                }
            }
            Slot {
                key: "claude"
                has: Prefs.s.showAi && ClaudeUsage.session !== null
                Chip {
                    id: aiChip
                    anchors.verticalCenter: parent.verticalCenter
                    implicitHeight: 36
                    hot: root.shown && root.popup === "ai"
                    onActivated: root.toggle("ai")
                    Glyph { anchors.verticalCenter: parent.verticalCenter; name: "auto_awesome"; size: 18; ink: root.claudeHot ? Lithic.amber : Lithic.goldInk }
                    Reading {
                        tag: "Claude"
                        value: ClaudeUsage.session ? Math.round(ClaudeUsage.session.pct) + "%" : ""
                        blade: ClaudeUsage.session ? Number(ClaudeUsage.session.pct) : 0
                        hot: root.claudeHot
                    }
                }
            }
            Slot {
                key: "system"
                has: Prefs.s.showSystem
                ruled: true
                Chip {
                    id: sysChip
                    readonly property bool strained: Ryoku.Sysinfo.cpu >= 0.9 || Prefs.s.showGpu && Ryoku.StatsFeed.gpuPct >= 95
                    anchors.verticalCenter: parent.verticalCenter
                    implicitHeight: 36
                    gap: 13
                    hot: root.shown && root.popup === "sys"
                    onActivated: root.toggle("sys")
                    Row {
                        anchors.verticalCenter: parent.verticalCenter
                        height: 22
                        spacing: 2
                        Repeater {
                            model: 9
                            Rectangle {
                                required property int index
                                readonly property var past: Ryoku.Sysinfo.cpuHistory || []
                                anchors.bottom: parent.bottom
                                width: 2
                                height: Math.max(2, 22 * Math.min(1, Number(past[past.length - 9 + index]) || 0))
                                color: index === 8 ? Lithic.fg : Lithic.fg3
                            }
                        }
                    }
                    Reading { tag: "CPU"; value: Math.round(Ryoku.Sysinfo.cpu * 100) + "%"; extra: Ryoku.Sysinfo.hasTemp ? Math.round(Ryoku.Sysinfo.tempC) + "°" : ""; hot: Ryoku.Sysinfo.cpu >= 0.9 }
                    Reading { visible: Prefs.s.showGpu && Ryoku.StatsFeed.gpuAvailable; tag: "GPU"; value: Math.round(Ryoku.StatsFeed.gpuPct) + "%"; extra: Ryoku.StatsFeed.gpuTempC > 0 ? Math.round(Ryoku.StatsFeed.gpuTempC) + "°" : ""; hot: Ryoku.StatsFeed.gpuPct >= 95 }
                    Reading { visible: Prefs.s.showDisk && Disks.main !== null; tag: "Disco"; value: Disks.main ? Math.round(Disks.main.pct) + "%" : ""; hot: Disks.main !== null && Disks.main.pct >= 90 }
                }
            }
            Slot {
                key: "volume"
                Chip {
                    anchors.verticalCenter: parent.verticalCenter
                    implicitHeight: 36
                    onActivated: if (root.sinkAudio) root.sinkAudio.muted = !root.muted
                    onWheeled: steps => {
                        if (root.sinkAudio)
                            root.sinkAudio.volume = Math.max(0, Math.min(Math.max(1, root.volume), root.volume + steps * Ryoku.Audio.volumeStep / 100));
                    }
                    Glyph {
                        anchors.verticalCenter: parent.verticalCenter
                        size: 17
                        ink: Lithic.fg2
                        name: Ryoku.Network.kind === "ethernet" ? "lan" : Ryoku.Network.kind !== "wifi" ? "wifi_off"
                            : Ryoku.Network.level > 0.66 ? "wifi" : Ryoku.Network.level > 0.33 ? "wifi_2_bar" : "wifi_1_bar"
                    }
                    Reading { tag: root.muted ? "Mudo" : "Vol"; value: Math.round(root.volume * 100) + "%"; blade: root.muted ? 0 : root.volume * 100 }
                }
            }
            Slot {
                key: "notices"
                Chip {
                    id: bellChip
                    anchors.verticalCenter: parent.verticalCenter
                    gap: 4
                    hot: root.shown && root.popup === "notifs"
                    onActivated: root.toggle("notifs")
                    onSecondary: Ryoku.Toggles.toggleDnd()
                    Glyph { name: Ryoku.Toggles.dnd ? "notifications_off" : "notifications"; size: 17; ink: root.unread > 0 ? Lithic.goldInk : Lithic.fg2 }
                    Tag { visible: root.unread > 0; anchors.verticalCenter: parent.verticalCenter; ink: Lithic.goldInk; font.pixelSize: 10; text: String(root.unread) }
                }
            }
        }

        // arranging: one area takes every press, so no module acts while it moves
        MouseArea {
            anchors.fill: parent
            visible: Prefs.s.arranging
            z: 3
            acceptedButtons: Qt.LeftButton | Qt.RightButton
            cursorShape: root.held !== "" ? Qt.ClosedHandCursor : Qt.OpenHandCursor
            property real grab: 0
            onPressed: mouse => {
                const slot = root.slots.find(s => s.visible && mouse.x >= s.x && mouse.x < s.x + s.width);
                if (!slot || mouse.button !== Qt.LeftButton)
                    return;
                grab = mouse.x - slot.x;
                root.wantX = bar.x + slot.x;
                root.draft = { left: root.order.left, right: root.order.right };
                root.held = slot.key;
            }
            onPositionChanged: mouse => { if (root.held !== "") root.carry(bar.x + mouse.x - grab); }
            onReleased: root.drop(true)
            // on the click, not the press: the seal below would hear the release
            onClicked: mouse => {
                if (mouse.x < sealEnd.x)
                    return;
                if (mouse.button === Qt.RightButton)
                    Prefs.arrange("", "");
                else
                    Prefs.finish();
            }
            onCanceled: root.drop(false)
        }
    }

    CutRect {
        visible: Prefs.s.arranging
        anchors.horizontalCenter: bar.horizontalCenter
        y: bar.y + bar.height + 8
        width: hint.width + 26
        height: 28
        cut: 5
        fill: Prefs.paper
        strokeWidth: 1
        strokeColor: Lithic.gold
        Label { id: hint; anchors.centerIn: parent; typeRole: "caption"; text: "Arrastra los módulos. Presiona 刻 para terminar, o clic derecho para el orden original." }
    }

    Sheet {
        id: sheet
        readonly property var pages: ({
            music: { body: musicPanel, page: 1, place: "Música", gloss: "音楽", code: "MUSICA", width: 440 },
            calendar: { body: calendarPanel, page: 2, place: "Calendario", gloss: "暦", code: "CALENDARIO", width: 440 },
            ai: { body: aiPanel, page: 3, place: "Claude", gloss: "知能", code: "CLAUDE", width: 440 },
            sys: { body: sysPanel, page: 4, place: "Sistema", gloss: "系統", code: "SISTEMA", width: 480 },
            notifs: { body: notifPanel, page: 7, place: "Avisos", gloss: "通知", code: "AVISOS", width: 480 },
            tsuba: { body: tsubaPanel, page: 8, place: "Tsuba", gloss: "鍔", code: "TSUBA", width: 440 },
            find: { body: finder, page: 9, place: "Buscar", gloss: "探す", code: "BUSCAR", width: 600 }
        })
        readonly property var now: pages[root.popup] || pages.music
        readonly property real middleOf: root.origin ? bar.x + root.origin.parent.x + root.origin.x + root.origin.width / 2 : root.width / 2

        page: now.page
        place: now.place
        gloss: now.gloss
        code: now.code
        fullHeight: Math.min(root.height - y - 16, now.body.implicitHeight + 101)
        visible: root.popup !== "" && height > 1
        x: Math.round(Math.max(bar.x, Math.min(bar.x + bar.width - now.width, middleOf - now.width / 2)))
        y: bar.y + bar.height + 8
        // stepped like the side it hangs from; the clock's is level
        side: root.origin === dateChip ? 0 : middleOf < root.width / 2 ? -1 : 1
        lean: side
        width: now.width
        height: root.shown ? fullHeight : 0
        opacity: root.shown ? 1 : 0

        Behavior on x { enabled: root.morph; NumberAnimation { duration: Prefs.ms(320); easing.type: Easing.BezierSpline; easing.bezierCurve: Lithic.curveMove } }
        Behavior on lean { enabled: root.morph; NumberAnimation { duration: Prefs.ms(320); easing.type: Easing.BezierSpline; easing.bezierCurve: Lithic.curveMove } }
        Behavior on width { enabled: root.morph; NumberAnimation { duration: Prefs.ms(320); easing.type: Easing.BezierSpline; easing.bezierCurve: Lithic.curveMove } }
        Behavior on height {
            NumberAnimation {
                duration: Prefs.ms(!root.shown ? 380 : root.morph ? 320 : 440)
                easing.type: Easing.BezierSpline
                easing.bezierCurve: !root.shown ? Lithic.curveClose : root.morph ? Lithic.curveMove : Lithic.curveOpen
            }
        }
        Behavior on opacity { NumberAnimation { duration: root.shown ? 0 : Prefs.ms(380); easing.type: Easing.InQuad } }

        // presses on the sheet stay on the sheet
        MouseArea { anchors.fill: parent; z: -1; acceptedButtons: Qt.AllButtons }

        Item {
            id: content
            property real shift: 0
            x: 30
            y: 59
            width: parent.width - 60
            height: Math.max(0, Math.min(parent.height - 59, sheet.fullHeight - 93))
            clip: true
            opacity: 1 - shift
            NumberAnimation { id: rise; target: content; property: "shift"; from: 1; to: 0; duration: Prefs.ms(280); easing.type: Easing.OutCubic }

            MusicPanel { id: musicPanel; width: parent.width; y: 8 * content.shift; visible: root.popup === "music" }
            CalendarPanel { id: calendarPanel; width: parent.width; y: 8 * content.shift; visible: root.popup === "calendar" }
            AiPanel { id: aiPanel; width: parent.width; y: 8 * content.shift; visible: root.popup === "ai" }
            SysPanel { id: sysPanel; width: parent.width; y: 8 * content.shift; visible: root.popup === "sys" }
            TsubaPanel { id: tsubaPanel; width: parent.width; y: 8 * content.shift; visible: root.popup === "tsuba"; onDone: root.close() }
            NotifPanel { id: notifPanel; width: parent.width; y: 8 * content.shift; visible: root.popup === "notifs"; onDone: root.close() }
            Finder { id: finder; width: parent.width; height: implicitHeight; y: 8 * content.shift; visible: root.popup === "find" }
        }
    }
}
