import QtQuick
import shell.services as Ryoku
import Lithic

// The dashboard, which comes down from the top of the frame. Rest the pointer on
// the middle of the top border to open it; it leaves when the pointer does.
Item {
    id: root
    property string popup: ""
    property bool shown: false
    property int tab: 0
    // opened by the pointer, so it goes with it
    property bool passing: false
    property bool moved: false
    readonly property Item box: sheet.box
    readonly property Item edge: edge
    readonly property var tabs: [{ key: "dash", icon: "dashboard", name: "Tablero" }, { key: "music", icon: "queue_music", name: "Música" }, { key: "perf", icon: "speed", name: "Rendimiento" }, { key: "weather", icon: "partly_cloudy_day", name: "Clima" }]
    readonly property var pages: [home, music, perf, sky]
    readonly property bool active: popup !== ""
    signal opened()
    width: 900
    height: 584 + Prefs.s.border

    function show(key, passing) {
        const next = Math.max(0, root.tabs.findIndex(t => t.key === key));
        if (root.active && !gone.running) {
            if (root.tab === next && !passing)
                root.close();
            root.tab = next;
            return;
        }
        gone.stop();
        root.opened();
        root.moved = false;
        root.tab = next;
        root.passing = passing === true;
        root.popup = "dash";
        ready.restart();
    }
    function close() {
        if (!root.active || gone.running)
            return;
        ready.stop();
        root.shown = false;
        gone.restart();
    }
    Timer { id: ready; interval: 24; onTriggered: { root.shown = true; root.moved = true; } }
    Timer { id: gone; interval: Prefs.ms(200) + 30; onTriggered: root.popup = "" }
    onActiveChanged: {
        Ryoku.Sysinfo.setActive(root, active);
        Ryoku.StatsFeed.setActive(root, active);
        Disks.users += active ? 1 : -1;
    }
    Component.onDestruction: {
        Ryoku.Sysinfo.setActive(root, false);
        Ryoku.StatsFeed.setActive(root, false);
        if (active)
            Disks.users -= 1;
    }

    Item {
        id: edge
        anchors.horizontalCenter: parent.horizontalCenter
        width: 460
        height: Prefs.s.border
        HoverHandler { id: near }
        Timer { interval: 140; running: near.hovered && Prefs.s.hoverTop && !root.active; onTriggered: root.show(root.tabs[root.tab].key, true) }
    }
    Timer { interval: 380; running: root.passing && root.shown && !near.hovered && !over.hovered; onTriggered: root.close() }

    Sheet {
        id: sheet
        y: Prefs.s.border
        width: parent.width
        height: parent.height - y
        edge: "top"
        shown: root.shown
        morph: root.moved && root.active
        wide: root.pages[root.tab].width + 40
        tall: root.pages[root.tab].height + 92
        HoverHandler { id: over }
        Item {
            id: head
            x: 20
            y: 8
            width: parent.width - 40
            height: 54
            readonly property real step: width / root.tabs.length
            Repeater {
                model: root.tabs
                Item {
                    id: one
                    required property var modelData
                    required property int index
                    readonly property bool on: root.tab === index
                    objectName: "tab-" + modelData.key
                    x: index * head.step
                    width: head.step
                    height: 50
                    Rectangle { anchors.fill: parent; anchors.margins: 2; radius: 10; color: WkInk.field; opacity: hover.hovered ? 1 : 0; Behavior on opacity { NumberAnimation { duration: Prefs.ms(130) } } }
                    Glyph { y: 6; anchors.horizontalCenter: parent.horizontalCenter; name: one.modelData.icon; size: 20; filled: one.on; ink: one.on ? WkInk.sel : WkInk.fg2 }
                    WkText { y: 28; width: parent.width; horizontalAlignment: Text.AlignHCenter; font.pixelSize: 12; font.weight: Font.DemiBold; color: one.on ? WkInk.sel : WkInk.fg2; text: one.modelData.name }
                    HoverHandler { id: hover; cursorShape: Qt.PointingHandCursor }
                    TapHandler { gesturePolicy: TapHandler.ReleaseWithinBounds; onTapped: { root.passing = false; root.tab = one.index; } }
                }
            }
            Rectangle { y: 53; width: parent.width; height: 1; color: WkInk.lift }
            Rectangle {
                y: 51; width: 56; height: 3; radius: 1.5; color: WkInk.sel
                x: head.step * root.tab + (head.step - width) / 2
                Behavior on x { enabled: root.moved; WkMove {} }
            }
        }
        WheelHandler {
            acceptedDevices: PointerDevice.Mouse
            onWheel: event => root.tab = Math.max(0, Math.min(3, root.tab + (event.angleDelta.y > 0 ? -1 : 1)))
        }
        // the pages in a row, which slides
        Item {
            id: strip
            readonly property real step: 900
            property real at: root.tab
            Behavior on at { enabled: root.moved; WkMove { id: glide } }
            x: 20 - at * step
            y: 74
            DashHome { id: home; x: 0; live: root.active && root.tab === 0; visible: root.active && strip.at < 1 }
            DashMusic { id: music; x: strip.step; live: root.active && root.tab === 1; visible: root.active && Math.abs(strip.at - 1) < 1 }
            DashPerf { id: perf; x: strip.step * 2; live: root.active && root.tab === 2; visible: root.active && Math.abs(strip.at - 2) < 1 }
            DashSky { id: sky; x: strip.step * 3; live: root.active && root.tab === 3; visible: root.active && strip.at > 2 }
        }
    }
}
