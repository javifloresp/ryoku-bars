import QtQuick
import Quickshell.Widgets
import shell.services as Ryoku
import Lithic

// The machine: how the processor and the graphics card have been doing, the
// memory, the network, every disk, and who holds the memory.
Item {
    id: root
    property bool live: false
    width: 800
    height: 470
    onLiveChanged: Hungry.users += live ? 1 : -1
    Component.onDestruction: if (live) Hungry.users -= 1
    // the curves are drawn once the page has stopped
    property bool calm: false
    onVisibleChanged: if (!visible) calm = false
    Timer { interval: Prefs.ms(400) + 20; running: root.live && !root.calm; onTriggered: root.calm = true }
    readonly property var mon: Ryoku.Sysinfo.monitor
    readonly property var gfx: Ryoku.StatsFeed.graphics
    readonly property var gpuPast: { const all = Object.values(Ryoku.StatsFeed.gpuHistories || {}); return all.length > 0 ? all[0] : []; }

    function rate(bps) { return bps >= 1048576 ? (bps / 1048576).toFixed(1) + " MB/s" : Math.round(bps / 1024) + " kB/s"; }
    function gib(bytes) { const g = bytes / 1073741824; return g >= 1000 ? (g / 1024).toFixed(1) + " TB" : g >= 10 ? Math.round(g) + " GB" : g >= 1 ? g.toFixed(1) + " GB" : Math.round(g * 1024) + " MB"; }
    // the maker's words around a chip's name say nothing
    function chip(name) { return String(name || "").replace(/\(R\)|\(TM\)|NVIDIA|GeForce|AMD|Intel|Core|\d+-Core|Processor|CPU|Graphics/g, "").replace(/@.*/, "").replace(/\s+/g, " ").trim(); }

    component Badge: Rectangle {
        property string icon: ""
        width: 38; height: 38; radius: 12
        color: WkInk.tint
        Glyph { anchors.centerIn: parent; name: parent.icon; size: 21; filled: true; ink: WkInk.sel }
    }
    component Fact: Rectangle {
        property string icon: ""
        property string says: ""
        property bool alarm: false
        visible: says !== ""
        width: words.width + 34; height: 26; radius: 13
        color: WkInk.ground
        Glyph { x: 9; anchors.verticalCenter: parent.verticalCenter; name: parent.icon; size: 14; ink: parent.alarm ? WkInk.amber : WkInk.sel }
        WkText { id: words; x: 26; anchors.verticalCenter: parent.verticalCenter; font.pixelSize: 11; font.weight: Font.DemiBold; font.features: { "tnum": 1 }; color: parent.alarm ? WkInk.amber : WkInk.fg; text: parent.says }
    }
    // a chip: its name, how loaded it is now and the last minutes behind
    component Chip: ClippingRectangle {
        id: card
        property string icon: ""
        property string name: ""
        property string model: ""
        property real part: 0
        property var past: []
        property bool alarm: false
        default property alias facts: facts.data
        width: 395; height: 178; radius: 16
        color: WkInk.card
        WkGraph { y: parent.height - height; width: parent.width; height: 80; values: root.calm ? card.past : []; ink: card.alarm ? WkInk.amber : WkInk.sel }
        Badge { x: 16; y: 16; icon: card.icon }
        Column {
            x: 66; y: 16; width: 200
            WkText { width: parent.width; font.pixelSize: 15; font.weight: Font.DemiBold; text: card.name }
            WkTag { width: parent.width; text: card.model }
        }
        Row {
            anchors.right: parent.right
            anchors.rightMargin: 18
            y: 8
            WkText { id: figure; font.pixelSize: 44; font.weight: Font.Bold; font.features: { "tnum": 1 }; color: card.alarm ? WkInk.amber : WkInk.fg; text: String(Math.round(card.part * 100)) }
            WkText { anchors.baseline: figure.baseline; font.pixelSize: 18; font.weight: Font.DemiBold; quiet: true; text: "%" }
        }
        Row { id: facts; x: 14; y: 66; spacing: 6 }
    }

    Chip {
        icon: "memory"; name: "Procesador"; model: root.chip(root.mon ? root.mon.cpuName : "")
        part: Ryoku.Sysinfo.cpu; past: Ryoku.Sysinfo.cpuHistory; alarm: Ryoku.Sysinfo.cpu >= 0.9
        Fact { icon: "thermostat"; says: Ryoku.Sysinfo.hasTemp ? Math.round(Ryoku.Sysinfo.tempC) + "°" : ""; alarm: Ryoku.Sysinfo.tempC >= 88 }
        Fact { icon: "speed"; says: root.mon && Number(root.mon.cpuFrequencyGhz) > 0 ? Number(root.mon.cpuFrequencyGhz).toFixed(1) + " GHz" : "" }
        Fact { icon: "mode_fan"; says: Ryoku.StatsFeed.fanRpm > 0 ? Math.round(Ryoku.StatsFeed.fanRpm) + " rpm" : "" }
    }
    Chip {
        x: 405
        icon: "developer_board"; name: "Gráfica"; model: root.chip(root.gfx ? root.gfx.gpuName : "")
        part: Ryoku.StatsFeed.gpuPct / 100; past: root.gpuPast; alarm: Ryoku.StatsFeed.gpuTempC >= 85
        Fact { icon: "thermostat"; says: Ryoku.StatsFeed.gpuTempC > 0 ? Math.round(Ryoku.StatsFeed.gpuTempC) + "°" : ""; alarm: Ryoku.StatsFeed.gpuTempC >= 85 }
        Fact { icon: "bolt"; says: Ryoku.StatsFeed.gpuPowerW > 0 ? Math.round(Ryoku.StatsFeed.gpuPowerW) + " W" : "" }
        Fact { icon: "memory_alt"; says: root.gfx && Number(root.gfx.gpuMemoryTotalGiB) > 0 ? Number(root.gfx.gpuMemoryUsedGiB).toFixed(1) + " de " + Math.round(root.gfx.gpuMemoryTotalGiB) + " GB" : "" }
    }

    WkCard {
        y: 188; width: 236; height: 168; radius: 16
        WkRing {
            x: 16; y: 22; width: 124; thick: 11; part: Ryoku.Sysinfo.mem; alarm: part >= 0.9
            Column {
                anchors.centerIn: parent
                WkText { anchors.horizontalCenter: parent.horizontalCenter; font.pixelSize: 27; font.weight: Font.Bold; font.features: { "tnum": 1 }; text: Math.round(Ryoku.Sysinfo.mem * 100) + "%" }
                WkTag { anchors.horizontalCenter: parent.horizontalCenter; text: "memoria" }
            }
        }
        Column {
            x: 152; anchors.verticalCenter: parent.verticalCenter; spacing: 12
            Repeater {
                model: [["En uso", Ryoku.Sysinfo.memUsedGiB, WkInk.sel], ["Libre", Ryoku.Sysinfo.memTotalGiB - Ryoku.Sysinfo.memUsedGiB, WkInk.lift]]
                Column {
                    id: half
                    required property var modelData
                    Row { spacing: 6; Rectangle { anchors.verticalCenter: parent.verticalCenter; width: 8; height: 8; radius: 4; color: half.modelData[2] } WkTag { text: half.modelData[0] } }
                    WkText { font.pixelSize: 16; font.weight: Font.DemiBold; font.features: { "tnum": 1 }; text: half.modelData[1].toFixed(1) + " GB" }
                }
            }
        }
    }
    // what comes in above the line, what goes out below
    ClippingRectangle {
        x: 246; y: 188; width: 268; height: 168; radius: 16
        color: WkInk.card
        readonly property real scale: Math.max(65536, ...Array.from(Ryoku.StatsFeed.netDownHist || []).map(Number), ...Array.from(Ryoku.StatsFeed.netUpHist || []).map(Number))
        id: net
        WkGraph { y: 62; width: parent.width; height: 53; values: root.calm ? Ryoku.StatsFeed.netDownHist : []; most: net.scale }
        WkGraph { y: 116; width: parent.width; height: 52; under: true; values: root.calm ? Ryoku.StatsFeed.netUpHist : []; most: net.scale; ink: WkInk.amber }
        Repeater {
            model: [["arrow_downward", "Baja", Ryoku.StatsFeed.downBps, WkInk.sel], ["arrow_upward", "Sube", Ryoku.StatsFeed.upBps, WkInk.amber]]
            Item {
                id: way
                required property var modelData
                required property int index
                x: 16 + index * 124; y: 14; width: 116; height: 40
                Rectangle { width: 28; height: 28; y: 5; radius: 14; color: Qt.tint(WkInk.ground, Qt.alpha(way.modelData[3], 0.22)); Glyph { anchors.centerIn: parent; name: way.modelData[0]; size: 16; ink: way.modelData[3] } }
                Column { x: 36; WkTag { text: way.modelData[1] } WkText { font.weight: Font.DemiBold; font.features: { "tnum": 1 }; text: root.rate(way.modelData[2]) } }
            }
        }
    }
    WkCard {
        x: 524; y: 188; width: 276; height: 168; radius: 16
        Column {
            x: 16; width: parent.width - 32; anchors.verticalCenter: parent.verticalCenter; spacing: 14
            Repeater {
                model: Disks.disks.slice(0, 3)
                Item {
                    id: disk
                    required property var modelData
                    readonly property bool full: modelData.pct >= 90
                    width: parent.width
                    height: 40
                    Glyph { y: 2; name: disk.modelData.tran === "usb" ? "usb" : "hard_drive"; size: 20; ink: disk.modelData.mounted ? WkInk.sel : WkInk.fg3 }
                    WkText { x: 30; width: parent.width - 30 - right.width - 8; font.pixelSize: 12; font.weight: Font.DemiBold; text: disk.modelData.model }
                    WkTag { id: right; anchors.right: parent.right; text: disk.modelData.mounted ? Math.round(disk.modelData.pct) + "%" : root.gib(disk.modelData.size) }
                    WkLine { visible: disk.modelData.mounted; x: 30; y: 20; width: parent.width - 30; part: disk.modelData.pct / 100; alarm: disk.full }
                    WkTag { x: 30; y: disk.modelData.mounted ? 27 : 20; text: disk.modelData.mounted ? root.gib(disk.modelData.total - disk.modelData.used) + " libres de " + root.gib(disk.modelData.total) : "Sin montar" }
                    WkPress { visible: !disk.modelData.mounted && disk.modelData.unmounted.length > 0; anchors.right: parent.right; y: 16; height: 24; text: "Montar"; onClicked: Disks.mount(disk.modelData.unmounted[0].dev) }
                }
            }
        }
    }

    WkTag { y: 366; height: 20; text: "Lo que más memoria usa" }
    Row {
        y: 390
        spacing: 8
        Repeater {
            model: Hungry.apps
            WkCard {
                id: app
                required property var modelData
                readonly property real share: modelData.bytes / Math.max(1, Hungry.apps[0].bytes)
                width: (800 - 8 * 4) / 5; height: 80
                Image { id: art; x: 12; y: 14; width: 26; height: 26; source: Ryoku.Icons.appIcon(app.modelData.name); sourceSize: Qt.size(52, 52); fillMode: Image.PreserveAspectFit; asynchronous: true }
                Glyph { visible: art.status !== Image.Ready; anchors.centerIn: art; name: "terminal"; size: 22; ink: WkInk.fg3 }
                WkText { x: 48; y: 12; width: parent.width - 58; font.pixelSize: 12; text: ({ qs: "Ryoku", "ryogami-live": "Fondo vivo", postgres: "PostgreSQL" })[app.modelData.name] || app.modelData.name.charAt(0).toUpperCase() + app.modelData.name.slice(1) }
                WkText { x: 48; y: 28; font.pixelSize: 13; font.weight: Font.Bold; font.features: { "tnum": 1 }; text: root.gib(app.modelData.bytes) }
                WkLine { x: 12; y: 58; width: parent.width - 24; part: app.share }
            }
        }
    }
}
