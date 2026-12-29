import QtQuick
import Quickshell.Widgets
import shell.services as Ryoku
import Lithic

// The machine: how the processor and the graphics card have been doing, the
// memory, the network, the disks and who holds the memory.
Item {
    id: root
    property bool live: false
    property bool calm: false
    readonly property var hints: []
    implicitWidth: 860
    implicitHeight: 464
    // what reads the disks and the programs is started once nothing moves: starting
    // a program costs a frame
    property bool reading: false
    function read(on) {
        if (on === reading)
            return;
        reading = on;
        Hungry.users += on ? 1 : -1;
        Disks.users += on ? 1 : -1;
    }
    onCalmChanged: if (live && calm) read(true)
    onLiveChanged: {
        if (!live)
            read(false);
        Ryoku.Sysinfo.setActive(root, live);
        Ryoku.StatsFeed.setActive(root, live);
    }
    Component.onDestruction: { read(false); Ryoku.Sysinfo.setActive(root, false); Ryoku.StatsFeed.setActive(root, false); }

    // The readings go on for the pill while the island is closed. The page keeps
    // the last ones it showed, so nothing here is drawn again in the meantime.
    component Reading: Binding { when: root.live; restoreMode: Binding.RestoreNone }
    QtObject {
        id: now
        property real cpu: 0
        property var cpuPast: []
        property real temp: 0
        property bool hasTemp: false
        property real clock: 0
        property real fan: 0
        property real gpu: 0
        property var gpuPast: []
        property real gpuTemp: 0
        property real gpuWatts: 0
        property real gpuUsed: 0
        property real gpuTotal: 0
        property real mem: 0
        property real memUsed: 0
        property real memTotal: 0
        property real down: 0
        property real up: 0
        property var downPast: []
        property var upPast: []
    }
    readonly property var mon: Ryoku.Sysinfo.monitor
    readonly property var gfx: Ryoku.StatsFeed.graphics
    Reading { target: now; property: "cpu"; value: Ryoku.Sysinfo.cpu }
    Reading { target: now; property: "cpuPast"; value: Ryoku.Sysinfo.cpuHistory }
    Reading { target: now; property: "temp"; value: Ryoku.Sysinfo.tempC }
    Reading { target: now; property: "hasTemp"; value: Ryoku.Sysinfo.hasTemp }
    Reading { target: now; property: "clock"; value: root.mon ? Number(root.mon.cpuFrequencyGhz) || 0 : 0 }
    Reading { target: now; property: "fan"; value: Ryoku.StatsFeed.fanRpm }
    Reading { target: now; property: "gpu"; value: Ryoku.StatsFeed.gpuPct / 100 }
    Reading { target: now; property: "gpuPast"; value: Object.values(Ryoku.StatsFeed.gpuHistories || {})[0] || [] }
    Reading { target: now; property: "gpuTemp"; value: Ryoku.StatsFeed.gpuTempC }
    Reading { target: now; property: "gpuWatts"; value: Ryoku.StatsFeed.gpuPowerW }
    Reading { target: now; property: "gpuUsed"; value: root.gfx ? Number(root.gfx.gpuMemoryUsedGiB) || 0 : 0 }
    Reading { target: now; property: "gpuTotal"; value: root.gfx ? Number(root.gfx.gpuMemoryTotalGiB) || 0 : 0 }
    Reading { target: now; property: "mem"; value: Ryoku.Sysinfo.mem }
    Reading { target: now; property: "memUsed"; value: Ryoku.Sysinfo.memUsedGiB }
    Reading { target: now; property: "memTotal"; value: Ryoku.Sysinfo.memTotalGiB }
    Reading { target: now; property: "down"; value: Ryoku.StatsFeed.downBps }
    Reading { target: now; property: "up"; value: Ryoku.StatsFeed.upBps }
    Reading { target: now; property: "downPast"; value: Ryoku.StatsFeed.netDownHist }
    Reading { target: now; property: "upPast"; value: Ryoku.StatsFeed.netUpHist }

    function gib(bytes) { const g = bytes / 1073741824; return g >= 1000 ? (g / 1024).toFixed(1) + " TB" : g >= 10 ? Math.round(g) + " GB" : g >= 1 ? g.toFixed(1) + " GB" : Math.round(g * 1024) + " MB"; }
    // the maker's words around a chip's name say nothing
    function chip(name) { return String(name || "").replace(/\(R\)|\(TM\)|NVIDIA|GeForce|AMD|Intel|\d+-Core|Core|Processor|CPU|Graphics/g, "").replace(/@.*/, "").replace(/\s+/g, " ").trim(); }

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
        width: 424
        height: 168
        radius: 16
        color: AwInk.card
        AwGraph { y: parent.height - height; width: parent.width; height: 74; calm: root.calm; values: card.past; ink: card.alarm ? AwInk.amber : AwInk.sel }
        AwBadge { x: 16; y: 16; icon: card.icon; ink: card.alarm ? AwInk.amber : AwInk.sel }
        Column {
            x: 68
            y: 17
            width: 220
            AwText { width: parent.width; font.pixelSize: 15; font.weight: Font.DemiBold; text: card.name }
            AwTag { width: parent.width; text: card.model }
        }
        Row {
            anchors.right: parent.right
            anchors.rightMargin: 18
            y: 4
            AwText { id: figure; font.pixelSize: 46; font.weight: Font.Bold; font.features: { "tnum": 1 }; color: card.alarm ? AwInk.amber : AwInk.fg; text: String(Math.round(card.part * 100)) }
            AwText { anchors.baseline: figure.baseline; font.pixelSize: 18; font.weight: Font.DemiBold; quiet: true; text: "%" }
        }
        Row { id: facts; x: 14; y: 66; spacing: 6 }
    }
    Chip {
        icon: "memory"
        name: "Procesador"
        model: root.chip(root.mon ? root.mon.cpuName : "")
        part: now.cpu
        past: now.cpuPast
        alarm: now.cpu >= 0.9 || now.hasTemp && now.temp >= 88
        AwFact { icon: "thermostat"; alarm: now.temp >= 88; says: now.hasTemp ? Math.round(now.temp) + "°" : "" }
        AwFact { icon: "speed"; says: now.clock > 0 ? now.clock.toFixed(1) + " GHz" : "" }
        AwFact { icon: "mode_fan"; says: now.fan > 0 ? Math.round(now.fan) + " rpm" : "" }
    }
    Chip {
        x: 436
        icon: "developer_board"
        name: "Gráfica"
        model: root.chip(root.gfx ? root.gfx.gpuName : "")
        part: now.gpu
        past: now.gpuPast
        alarm: now.gpuTemp >= 85
        AwFact { icon: "thermostat"; alarm: now.gpuTemp >= 85; says: now.gpuTemp > 0 ? Math.round(now.gpuTemp) + "°" : "" }
        AwFact { icon: "bolt"; says: now.gpuWatts > 0 ? Math.round(now.gpuWatts) + " W" : "" }
        AwFact { icon: "memory_alt"; says: now.gpuTotal > 0 ? now.gpuUsed.toFixed(1) + " de " + Math.round(now.gpuTotal) + " GB" : "" }
    }

    AwCard {
        y: 180
        width: 250
        height: 168
        AwRing {
            x: 16
            y: 22
            width: 124
            thick: 11
            still: !root.calm
            part: now.mem
            alarm: part >= 0.9
            Column {
                anchors.centerIn: parent
                AwText { anchors.horizontalCenter: parent.horizontalCenter; font.pixelSize: 27; font.weight: Font.Bold; font.features: { "tnum": 1 }; text: Math.round(now.mem * 100) + "%" }
                AwTag { anchors.horizontalCenter: parent.horizontalCenter; text: "memoria" }
            }
        }
        Column {
            x: 156
            anchors.verticalCenter: parent.verticalCenter
            spacing: 12
            Repeater {
                model: [["En uso", now.memUsed, AwInk.sel], ["Libre", now.memTotal - now.memUsed, AwInk.lift]]
                Column {
                    id: half
                    required property var modelData
                    Row { spacing: 6; Rectangle { anchors.verticalCenter: parent.verticalCenter; width: 8; height: 8; radius: 4; color: half.modelData[2] } AwTag { text: half.modelData[0] } }
                    AwText { font.pixelSize: 16; font.weight: Font.DemiBold; font.features: { "tnum": 1 }; text: half.modelData[1].toFixed(1) + " GB" }
                }
            }
        }
    }
    AwFlow { x: 262; y: 180; width: 280; height: 168; calm: root.calm; down: now.down; up: now.up; downPast: now.downPast; upPast: now.upPast }
    AwCard {
        x: 554
        y: 180
        width: 306
        height: 168
        AwText { visible: Disks.disks.length === 0; anchors.centerIn: parent; quiet: true; text: "Leyendo los discos" }
        Column {
            x: 16
            width: parent.width - 32
            anchors.verticalCenter: parent.verticalCenter
            spacing: 12
            Repeater {
                model: Disks.disks.slice(0, 3)
                Item {
                    id: disk
                    required property var modelData
                    width: parent.width
                    height: 40
                    Glyph { y: 2; name: disk.modelData.tran === "usb" ? "usb" : "hard_drive"; size: 20; ink: disk.modelData.mounted ? AwInk.sel : AwInk.fg3 }
                    AwText { x: 30; width: parent.width - 30 - full.width - 8; font.pixelSize: 12; font.weight: Font.DemiBold; text: disk.modelData.model }
                    AwText { id: full; anchors.right: parent.right; font.pixelSize: 12; font.weight: Font.DemiBold; color: AwInk.fg2; text: disk.modelData.mounted ? Math.round(disk.modelData.pct) + "%" : root.gib(disk.modelData.size) }
                    AwLine { visible: disk.modelData.mounted; x: 30; y: 19; width: parent.width - 30; part: disk.modelData.pct / 100; alarm: disk.modelData.pct >= 90 }
                    AwTag { x: 30; y: disk.modelData.mounted ? 27 : 20; text: disk.modelData.mounted ? root.gib(disk.modelData.total - disk.modelData.used) + " libres de " + root.gib(disk.modelData.total) : "Sin montar" }
                    AwPress { visible: !disk.modelData.mounted && disk.modelData.unmounted.length > 0; anchors.right: parent.right; y: 16; height: 24; text: "Montar"; onClicked: Disks.mount(disk.modelData.unmounted[0].dev) }
                }
            }
        }
    }

    AwText { x: 4; y: 360; font.pixelSize: 12; font.weight: Font.DemiBold; color: AwInk.fg2; text: "Lo que más memoria usa" }
    Row {
        y: 382
        spacing: 10
        Repeater {
            model: Hungry.apps
            AwCard {
                id: app
                required property var modelData
                width: (860 - 40) / 5
                height: 82
                Image { id: art; x: 14; y: 14; width: 28; height: 28; source: Ryoku.Icons.appIcon(app.modelData.name); sourceSize: Qt.size(56, 56); fillMode: Image.PreserveAspectFit; asynchronous: true }
                Glyph { visible: art.status !== Image.Ready; anchors.centerIn: art; name: "terminal"; size: 23; ink: AwInk.fg3 }
                AwText { x: 52; y: 11; width: parent.width - 62; font.pixelSize: 12; color: AwInk.fg2; text: ({ qs: "Ryoku", "ryogami-live": "Fondo vivo", postgres: "PostgreSQL" })[app.modelData.name] || app.modelData.name.charAt(0).toUpperCase() + app.modelData.name.slice(1) }
                AwText { x: 52; y: 27; font.pixelSize: 15; font.weight: Font.Bold; font.features: { "tnum": 1 }; text: root.gib(app.modelData.bytes) }
                AwLine { x: 14; y: 62; width: parent.width - 28; part: app.modelData.bytes / Math.max(1, Hungry.apps[0].bytes) }
            }
        }
    }
}
