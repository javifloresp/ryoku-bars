import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Io
import shell.services as Ryoku
import Ryoku.Ui.Singletons
import "WeatherGlyph.js" as WeatherGlyph

// Nami: three islands hanging from the top edge, and panels that grow out of
// the island you click. Everything lives in one tall, transparent layer whose
// input mask is only the islands and the open panel, so opening a panel never
// maps, resizes or refocuses a surface: the compositor has nothing to animate
// and every motion is Nami's own (Motion.qml).
Item {
    id: root
    required property var modelData

    // all of these come from Nami's page in Ryoku Settings (Prefs.qml)
    readonly property real barH: Prefs.s.islandHeight
    readonly property real islandR: Prefs.s.islandRadius
    readonly property real flare: Prefs.s.flare
    readonly property real edge: Prefs.s.edgeGap
    readonly property real pad: Prefs.s.panelPad
    readonly property real gap: Prefs.s.panelGap
    readonly property color paper: Prefs.paper

    // the open panel, and the island it grows from (window coordinates)
    property string popup: ""
    property bool shown: false
    property rect from: Qt.rect(0, 0, 0, 0)

    function toggle(key, island) {
        if (root.popup === key && root.shown) {
            root.close();
            return;
        }
        root.from = Qt.rect(island.x, 0, island.width, root.barH);
        root.popup = key;
        root.shown = true;
        closeTimer.stop();
    }
    function close() {
        if (!root.shown)
            return;
        root.shown = false;
        closeTimer.restart();
    }

    Timer {
        id: closeTimer
        interval: Motion.spatialMs
        onTriggered: if (!root.shown) root.popup = ""
    }

    Component.onCompleted: {
        Ryoku.Shells.activeBarEdge = "top";
        AudioWatch.users += 1;
    }
    Component.onDestruction: AudioWatch.users -= 1
    Connections {
        target: AudioWatch
        function onPanelAsked(key) {
            if (root.modelData !== Quickshell.screens[0])
                return;
            if (["music", "calendar", "ai"].includes(key))
                root.toggle(key, centerIsland);
            else if (["sys", "quick", "bt", "notifs"].includes(key))
                root.toggle(key, rightIsland);
        }
    }

    PanelWindow {
        id: win
        screen: root.modelData
        color: "transparent"
        anchors { top: true; left: true; right: true }
        implicitHeight: root.modelData ? root.modelData.height : 1440
        exclusionMode: ExclusionMode.Normal
        exclusiveZone: root.barH
        WlrLayershell.layer: WlrLayer.Top
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
        WlrLayershell.namespace: "nami-bar"

        mask: Region {
            Region { item: leftIsland }
            Region { item: centerIsland }
            Region { item: rightIsland }
            Region { item: root.popup !== "" ? panel : null }
            Region { item: root.shown ? scrim : null }
        }

        // while a panel is open, a click anywhere else closes it
        MouseArea {
            id: scrim
            anchors.fill: parent
            enabled: root.shown
            acceptedButtons: Qt.AllButtons
            onPressed: root.close()
        }

        // ---- audio bars hanging from the top edge in the gaps between islands ----
        component GapBars: Bars {
            id: gap
            property real from: 0
            property real to: 0
            readonly property real room: Math.max(0, to - from - 2 * root.flare - 16)
            x: from + root.flare + 8
            y: 0
            width: room
            height: Prefs.s.gapHeight
            hang: true
            mirror: true
            gain: Prefs.s.gapGain / 100
            barWidth: 4
            spacing: 4
            minHeight: 3
            count: Math.max(0, Math.floor((room + spacing) / (barWidth + spacing)))
            visible: Prefs.s.gapBars && count > 0
            running: visible && Ryoku.Media.playing === true
            // dark reads on light wallpapers, light on dark ones, accent follows
            // the theme; auto measures what is really behind this gap
            readonly property bool auto: Prefs.s.gapColor === "auto"
            property bool behindIsLight: true
            color: Prefs.s.gapColor === "accent" ? Ryoku.Theme.primary
                : Prefs.s.gapColor === "light" || (auto && !behindIsLight) ? "#f2f4f7" : Ryoku.Theme.surface
            Behavior on color { ColorAnimation { duration: 600 } }
            opacity: Prefs.s.gapOpacity / 100

            function measure() {
                if (!auto || !visible || room < 40 || !root.modelData || sampler.running)
                    return;
                const sx = Math.round(root.modelData.x + x), sy = Math.round(root.modelData.y);
                sampler.command = ["sh", "-c", "grim -g '" + sx + "," + sy + " " + Math.round(room) + "x" + Math.round(root.barH)
                    + "' -t ppm - | magick - -colorspace gray -resize 1x1! -format '%[fx:mean]' info:"];
                sampler.running = true;
            }
            Process {
                id: sampler
                stdout: StdioCollector {
                    onStreamFinished: {
                        const v = Number(text);
                        if (!isFinite(v))
                            return;
                        // a band in the middle keeps the last choice, so the bars'
                        // own colour cannot flip the answer back and forth
                        if (v > 0.58) gap.behindIsLight = true;
                        else if (v < 0.42) gap.behindIsLight = false;
                    }
                }
            }
            Timer {
                interval: 15000
                running: gap.auto && gap.visible
                repeat: true
                triggeredOnStart: true
                onTriggered: gap.measure()
            }
            Connections {
                target: Ryoku.Theme
                function onPrimaryChanged() { remeasure.restart(); }
            }
            Timer { id: remeasure; interval: 1500; onTriggered: gap.measure() }
        }
        GapBars {
            from: leftIsland.x + leftIsland.width
            to: centerIsland.x
        }
        GapBars {
            from: centerIsland.x + centerIsland.width
            to: rightIsland.x
        }

        // ---- the panel, drawn under the islands so it grows out of them ----
        Hanging {
            id: panel
            visible: root.popup !== ""
            color: root.paper
            radius: Prefs.s.panelRadius
            flare: root.flare

            readonly property Item body: root.popup === "music" ? musicPanel
                : root.popup === "quick" ? quickPanel
                : root.popup === "calendar" ? calendarPanel
                : root.popup === "notifs" ? notifPanel
                : root.popup === "ai" ? aiPanel
                : root.popup === "sys" ? sysPanel
                : root.popup === "bt" ? btPanel : null
            readonly property real targetW: body ? Math.max(root.from.width, body.implicitWidth + root.pad * 2) : root.from.width
            readonly property real targetH: body ? root.barH + root.gap + body.implicitHeight + root.pad : root.barH
            readonly property real fromCenter: root.from.x + root.from.width / 2
            readonly property real targetX: Math.max(root.flare + 4,
                Math.min(win.width - targetW - root.flare - 4, fromCenter - targetW / 2))

            x: root.shown ? targetX : root.from.x
            y: 0
            width: root.shown ? targetW : root.from.width
            height: root.shown ? targetH : root.from.height

            Behavior on x { NumberAnimation { duration: Motion.spatialMs; easing.type: Easing.BezierSpline; easing.bezierCurve: Motion.spatial } }
            Behavior on width { NumberAnimation { duration: Motion.spatialMs; easing.type: Easing.BezierSpline; easing.bezierCurve: Motion.spatial } }
            Behavior on height { NumberAnimation { duration: Motion.spatialMs; easing.type: Easing.BezierSpline; easing.bezierCurve: Motion.spatial } }

            Item {
                id: content
                anchors.fill: parent
                anchors.topMargin: root.barH + root.gap
                anchors.leftMargin: root.pad
                anchors.rightMargin: root.pad
                anchors.bottomMargin: root.pad
                clip: true
                opacity: root.shown ? 1 : 0
                Behavior on opacity {
                    NumberAnimation {
                        duration: root.shown ? Motion.effectsMs + 80 : Motion.exitMs
                        easing.type: Easing.BezierSpline
                        easing.bezierCurve: root.shown ? Motion.effects : Motion.exit
                    }
                }

                MusicPanel {
                    id: musicPanel
                    width: parent.width
                    visible: root.popup === "music"
                }
                QuickPanel {
                    id: quickPanel
                    width: parent.width
                    visible: root.popup === "quick"
                    onDone: root.close()
                }
                CalendarPanel {
                    id: calendarPanel
                    width: parent.width
                    visible: root.popup === "calendar"
                }
                NotifPanel {
                    id: notifPanel
                    width: parent.width
                    visible: root.popup === "notifs"
                }
                AiPanel {
                    id: aiPanel
                    width: parent.width
                    visible: root.popup === "ai"
                }
                SysPanel {
                    id: sysPanel
                    width: parent.width
                    visible: root.popup === "sys"
                }
                BtPanel {
                    id: btPanel
                    width: parent.width
                    visible: root.popup === "bt"
                    onDone: root.close()
                }
            }
        }

        // ---- left island: 力 and workspaces ----
        Hanging {
            id: leftIsland
            x: root.flare + root.edge
            y: 0
            width: leftRow.implicitWidth + 16
            height: root.barH
            color: root.popup !== "" && root.from.x === leftIsland.x ? "transparent" : root.paper
            radius: root.islandR
            flare: root.flare
            Behavior on width { NumberAnimation { duration: Motion.spatialFastMs; easing.type: Easing.BezierSpline; easing.bezierCurve: Motion.spatialFast } }

            Row {
                id: leftRow
                anchors.centerIn: parent
                spacing: 4
                Item {
                    width: 30
                    height: 26
                    StateLayer { anchors.fill: parent; hovered: lh.hovered; pressed: lt.pressed }
                    Text {
                        anchors.centerIn: parent
                        text: "力"
                        color: Ryoku.Theme.primary
                        font.family: Ryoku.Theme.fontJp
                        font.pixelSize: 15
                        font.weight: Font.Bold
                    }
                    HoverHandler { id: lh; cursorShape: Qt.PointingHandCursor }
                    TapHandler {
                        id: lt
                        onTapped: { root.close(); Ryoku.ShellState.requestSurface("launcher", root.modelData.name); }
                    }
                    // right click: Nami's page in Ryoku Settings
                    TapHandler {
                        acceptedButtons: Qt.RightButton
                        onTapped: { root.close(); Bus.run("hub open subshell-settings/item:nami"); }
                    }
                }
                Workspaces {
                    anchors.verticalCenter: parent.verticalCenter
                    screenName: root.modelData.name
                }
            }
        }

        // ---- centre island: time and music ----
        Hanging {
            id: centerIsland
            x: Math.round((win.width - width) / 2)
            y: 0
            width: island.implicitWidth + 16
            height: root.barH
            color: root.popup !== "" && root.from.x === centerIsland.x ? "transparent" : root.paper
            radius: root.islandR
            flare: root.flare
            Behavior on width { NumberAnimation { duration: Motion.spatialMs; easing.type: Easing.BezierSpline; easing.bezierCurve: Motion.spatial } }

            Island {
                id: island
                anchors.centerIn: parent
                hotKey: root.shown ? root.popup : ""
                onClockClicked: root.toggle("calendar", centerIsland)
                onMediaClicked: root.toggle("music", centerIsland)
                onAiClicked: root.toggle("ai", centerIsland)
            }
        }

        // ---- right island: tray, status, notifications ----
        Hanging {
            id: rightIsland
            x: win.width - width - root.flare - root.edge
            y: 0
            width: rightRow.implicitWidth + 16
            height: root.barH
            color: root.popup !== "" && root.from.x === rightIsland.x ? "transparent" : root.paper
            radius: root.islandR
            flare: root.flare
            Behavior on width { NumberAnimation { duration: Motion.spatialFastMs; easing.type: Easing.BezierSpline; easing.bezierCurve: Motion.spatialFast } }

            Row {
                id: rightRow
                anchors.centerIn: parent
                spacing: 6

                TrayRow { visible: Prefs.s.showTray; anchors.verticalCenter: parent.verticalCenter }
                Rectangle {
                    visible: Prefs.s.showTray && Ryoku.Tray.items.length > 0
                    anchors.verticalCenter: parent.verticalCenter
                    width: 1
                    height: 14
                    color: Ryoku.Theme.outlineVariant
                }
                IconChip {
                    anchors.verticalCenter: parent.verticalCenter
                    visible: Prefs.s.showWeather && Ryoku.Weather.available
                    icon: WeatherGlyph.name(Ryoku.Weather.current ? Ryoku.Weather.current.icon : "")
                    filled: true
                    label: Ryoku.Weather.temp
                    hot: root.shown && root.popup === "calendar" && root.from.x === rightIsland.x
                    onActivated: root.toggle("calendar", rightIsland)
                }
                IconChip {
                    anchors.verticalCenter: parent.verticalCenter
                    visible: Prefs.s.showBluetooth && Ryoku.BluetoothPower.available
                    readonly property int linked: Ryoku.BluetoothPower.devices.filter(d => d.connected).length
                    icon: !Ryoku.Toggles.btOn ? "bluetooth_disabled" : linked > 0 ? "bluetooth_connected" : "bluetooth"
                    label: linked > 1 ? String(linked) : ""
                    tint: Ryoku.Toggles.btOn && linked > 0 ? Ryoku.Theme.primary : Ryoku.Theme.onSurfaceVariant
                    hot: root.shown && root.popup === "bt"
                    onActivated: root.toggle("bt", rightIsland)
                }
                IconChip {
                    anchors.verticalCenter: parent.verticalCenter
                    visible: Prefs.s.showUpdates && Ryoku.Updates.ryokuAvailable
                    icon: "system_update_alt"
                    label: Ryoku.Updates.ryokuPending > 0 ? String(Ryoku.Updates.ryokuPending) : ""
                    tint: Ryoku.Theme.primary
                    filled: true
                    onActivated: { root.close(); Bus.run("hub open updates"); }
                }
                SysChip {
                    anchors.verticalCenter: parent.verticalCenter
                    hot: root.shown && root.popup === "sys"
                    onActivated: root.toggle("sys", rightIsland)
                }
                Status {
                    anchors.verticalCenter: parent.verticalCenter
                    hot: root.shown && root.popup === "quick"
                    onActivated: root.toggle("quick", rightIsland)
                }
                Item {
                    width: 30
                    height: 26
                    anchors.verticalCenter: parent.verticalCenter
                    StateLayer {
                        anchors.fill: parent
                        hovered: bh.hovered || (root.shown && root.popup === "notifs")
                        pressed: bt.pressed
                    }
                    Glyph {
                        anchors.centerIn: parent
                        text: Ryoku.Toggles.dnd ? "notifications_off" : "notifications"
                        size: 17
                        color: Ryoku.Theme.onSurface
                    }
                    Rectangle {
                        visible: Ryoku.Notifs.hasUnread
                        width: 7
                        height: 7
                        radius: 4
                        color: Ryoku.Theme.primary
                        x: parent.width / 2 + 3
                        y: 4
                    }
                    HoverHandler { id: bh; cursorShape: Qt.PointingHandCursor }
                    TapHandler { id: bt; onTapped: root.toggle("notifs", rightIsland) }
                }
            }
        }
    }
}
