import QtQuick
import shell.services as Ryoku
import Lithic

// The machine: how loaded the processor and the graphics card are and have been,
// the memory, the network, the disks, and who holds the memory. Each measure is a
// lit disc, like the record.
Item {
    id: root
    property bool live: false
    implicitWidth: 904
    implicitHeight: 540
    readonly property var pieces: [cpu, gpu, memory, flow, disks, title].concat(Array.from({ length: apps.count }, (_, i) => apps.itemAt(i)).filter(a => a))
    readonly property var springs: pieces.map(p => p.spring)
    function lead(late) {
        pieces.forEach((p, i) => p.spring.send(1, late + i * 0.035, 0.46, Prefs.s.bounce ? 0.8 : 1));
        [cpu.dial, gpu.dial, ram, only].forEach((d, i) => d.lead(late + 0.1 + i * 0.05));
    }
    function key(event) { return false; }

    // Nothing moves any more: the curves take what came in the meantime, and what
    // reads the disks and the programs starts, because that costs a frame.
    readonly property bool calm: live && springs.every(s => s.still)
    property bool reading: false
    function read(on) {
        if (on === reading)
            return;
        reading = on;
        Hungry.users += on ? 1 : -1;
        Disks.users += on ? 1 : -1;
    }
    Timer { running: root.calm && !root.reading; interval: 120; onTriggered: root.read(true) }
    onLiveChanged: {
        if (!live)
            read(false);
        Ryoku.Sysinfo.setActive(root, live);
        Ryoku.StatsFeed.setActive(root, live);
    }
    Component.onDestruction: { read(false); Ryoku.Sysinfo.setActive(root, false); Ryoku.StatsFeed.setActive(root, false); }

    // The bar goes on reading with the window closed. The page keeps the last it
    // showed, so nothing here is drawn again in the meantime.
    component Reading: Binding { when: root.live; restoreMode: Binding.RestoreNone }
    QtObject {
        id: now
        property real cpu: 0
        property var cpuPast: []
        property real temp: 0
        property bool hasTemp: false
        property real clock: 0
        property real fan: 0
        property bool hasGpu: false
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
    Reading { target: now; property: "hasGpu"; value: Ryoku.StatsFeed.gpuAvailable === true }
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
    function rate(bps) { return bps >= 1048576 ? (bps / 1048576).toFixed(1) + " MB/s" : Math.round((bps || 0) / 1024) + " kB/s"; }
    // the maker's words around a chip's name say nothing
    function chip(name) { return String(name || "").replace(/\(R\)|\(TM\)|NVIDIA|GeForce|AMD|Intel|\d+-Core|Core|Processor|CPU|Graphics/g, "").replace(/@.*/, "").replace(/\s+/g, " ").trim(); }

    component Card: Piece {
        Rectangle { z: -1; anchors.fill: parent; radius: 20; color: EnInk.card }
    }
    // two figures that make a whole, each with its colour
    component Halves: Column {
        id: halves
        property var parts: []
        spacing: 12
        Repeater {
            model: 2
            Column {
                id: half
                required property int index
                Row { spacing: 6; Rectangle { anchors.verticalCenter: parent.verticalCenter; width: 8; height: 8; radius: 4; color: half.index === 0 ? EnInk.sel : EnInk.lift } EnTag { text: ["En uso", "Libre"][half.index] } }
                EnText { font.pixelSize: 16; font.weight: Font.DemiBold; font.features: { "tnum": 1 }; text: halves.parts[half.index] || "—" }
            }
        }
    }
    // a chip: how loaded it is now, its name and the last readings
    component Chip: Card {
        id: card
        property string name: ""
        property string model: ""
        property real part: 0
        property var past: []
        property bool alarm: false
        readonly property alias dial: dial
        default property alias facts: facts.data
        y: 24
        width: 422
        height: 190
        EnDial { id: dial; x: 16; y: 35; part: card.part; alarm: card.alarm }
        EnText { x: 152; y: 17; width: parent.width - 170 - most.width; font.pixelSize: 16; font.weight: Font.Bold; text: card.name }
        EnTag { x: 152; y: 38; width: parent.width - 170; text: card.model }
        EnTag { id: most; anchors.right: parent.right; anchors.rightMargin: 18; y: 21; font.features: { "tnum": 1 }; text: curve.held.length > 1 ? "Tope " + Math.round(Math.max(...Array.from(curve.held).slice(-48).map(Number)) * 100) + " %" : "" }
        Row { id: facts; x: 152; y: 62; spacing: 5 }
        EnGraph { id: curve; x: 152; y: 96; width: parent.width - 172; height: 78; empty: "Todavía sin historial"; calm: root.calm; values: card.past; ink: dial.tone }
    }
    Chip {
        id: cpu
        x: 24
        width: now.hasGpu ? 422 : 856
        name: "Procesador"
        model: root.chip(root.mon ? root.mon.cpuName : "")
        part: now.cpu
        past: now.cpuPast
        alarm: now.cpu >= 0.9 || now.hasTemp && now.temp >= 88
        EnFact { icon: "thermostat"; alarm: now.temp >= 88; says: now.hasTemp ? Math.round(now.temp) + "°" : "" }
        EnFact { icon: "speed"; says: now.clock > 0 ? now.clock.toFixed(1) + " GHz" : "" }
        EnFact { icon: "mode_fan"; says: now.fan > 0 ? Math.round(now.fan) + " rpm" : "" }
    }
    // without one, the processor takes its place
    Item {
        visible: now.hasGpu
        Chip {
            id: gpu
            x: 458
            name: "Gráfica"
            model: root.chip(root.gfx ? root.gfx.gpuName : "")
            part: now.gpu
            past: now.gpuPast
            alarm: now.gpuTemp >= 85
            EnFact { icon: "thermostat"; alarm: now.gpuTemp >= 85; says: now.gpuTemp > 0 ? Math.round(now.gpuTemp) + "°" : "" }
            EnFact { icon: "bolt"; says: now.gpuWatts > 0 ? Math.round(now.gpuWatts) + " W" : "" }
            EnFact { icon: "memory_alt"; says: now.gpuTotal > 0 ? now.gpuUsed.toFixed(1) + " de " + Math.round(now.gpuTotal) + " GB" : "" }
        }
    }

    Card {
        id: memory
        x: 24
        y: 226
        width: 262
        height: 168
        EnDial { id: ram; x: 16; y: 22; width: 124; part: now.mem; alarm: part >= 0.9; note: "memoria" }
        Halves { x: 158; anchors.verticalCenter: parent.verticalCenter; parts: now.memTotal > 0 ? [now.memUsed.toFixed(1) + " GB", (now.memTotal - now.memUsed).toFixed(1) + " GB"] : [] }
    }

    // what comes in above the line, what goes out below
    Card {
        id: flow
        x: 298
        y: 226
        width: 290
        height: 168
        readonly property real most: Math.max(65536, ...Array.from(now.downPast || []).map(Number), ...Array.from(now.upPast || []).map(Number))
        Repeater {
            model: 2
            Item {
                id: way
                required property int index
                x: 16 + index * 134
                y: 14
                Rectangle {
                    width: 34
                    height: 34
                    radius: 17
                    color: way.index === 0 ? EnInk.sel : EnInk.amber
                    Glyph { anchors.centerIn: parent; name: ["arrow_downward", "arrow_upward"][way.index]; size: 19; ink: EnInk.inkOnSel }
                }
                Column { x: 43; EnTag { text: ["Baja", "Sube"][way.index] } EnText { font.pixelSize: 15; font.weight: Font.DemiBold; font.features: { "tnum": 1 }; text: root.rate(way.index === 0 ? now.down : now.up) } }
            }
        }
        EnGraph { x: 16; y: 60; width: parent.width - 34; height: 50; empty: "Todavía sin historial"; calm: root.calm; values: now.downPast; most: flow.most }
        EnGraph { x: 16; y: 111; width: parent.width - 34; height: 43; under: true; calm: root.calm; values: now.upPast; most: flow.most; ink: EnInk.amber }
    }

    Card {
        id: disks
        x: 600
        y: 226
        width: 280
        height: 168
        readonly property var list: Disks.disks.slice(0, 3)
        // a single one is a disc too
        readonly property var one: list.length === 1 && list[0].mounted ? list[0] : null
        EnText { visible: disks.list.length === 0; anchors.centerIn: parent; quiet: true; text: "Leyendo los discos" }
        EnDial { id: only; visible: disks.one !== null; x: 16; y: 22; width: 124; part: disks.one ? disks.one.pct / 100 : 0; alarm: part >= 0.9; note: "disco" }
        Column {
            visible: disks.one !== null
            x: 158
            width: 110
            anchors.verticalCenter: parent.verticalCenter
            spacing: 8
            EnTag { width: parent.width; wrapMode: Text.Wrap; maximumLineCount: 2; color: EnInk.fg2; text: disks.one ? disks.one.model : "" }
            Halves { spacing: 6; parts: disks.one ? [root.gib(disks.one.used), root.gib(disks.one.total - disks.one.used)] : [] }
        }
        Column {
            visible: disks.one === null
            x: 16
            width: parent.width - 32
            anchors.verticalCenter: parent.verticalCenter
            spacing: disks.list.length > 2 ? 10 : 26
            Repeater {
                model: 3
                Item {
                    id: disk
                    required property int index
                    readonly property var of: disks.list[index] || null
                    readonly property bool there: of !== null && of.mounted
                    visible: of !== null
                    width: parent.width
                    height: 40
                    Glyph { y: 2; name: disk.of && disk.of.tran === "usb" ? "usb" : "hard_drive"; size: 20; filled: true; ink: disk.there ? EnInk.sel : EnInk.fg3 }
                    EnText { x: 30; width: parent.width - 38 - full.width; font.pixelSize: 12; font.weight: Font.DemiBold; text: disk.of ? disk.of.model : "" }
                    EnText { id: full; anchors.right: parent.right; font.pixelSize: 12; font.weight: Font.DemiBold; font.features: { "tnum": 1 }; color: EnInk.fg2; text: !disk.of ? "" : disk.there ? Math.round(disk.of.pct) + " %" : root.gib(disk.of.size) }
                    EnLine { visible: disk.there; x: 30; y: 19; width: parent.width - 30; part: disk.there ? disk.of.pct / 100 : 0; alarm: part >= 0.9 }
                    EnTag { x: 30; y: disk.there ? 27 : 20; text: disk.there ? root.gib(disk.of.total - disk.of.used) + " libres de " + root.gib(disk.of.total) : "Sin montar" }
                    EnPress { visible: disk.of !== null && !disk.there && disk.of.unmounted.length > 0; anchors.right: parent.right; y: 15; height: 25; text: "Montar"; onClicked: Disks.mount(disk.of.unmounted[0].dev) }
                }
            }
        }
    }

    Piece {
        id: title
        x: 28
        y: 406
        width: 400
        height: 18
        EnText { font.pixelSize: 12; font.weight: Font.DemiBold; color: EnInk.fg2; text: "Lo que más memoria usa" }
    }
    Repeater {
        id: apps
        model: 5
        Card {
            id: app
            required property int index
            readonly property var of: Hungry.apps[index] || null
            x: 24 + index * 173
            y: 432
            width: 164
            height: 84
            Image { id: art; x: 14; y: 14; width: 30; height: 30; source: app.of ? Ryoku.Icons.appIcon(app.of.name) : ""; sourceSize: Qt.size(60, 60); fillMode: Image.PreserveAspectFit; asynchronous: true }
            Glyph { visible: art.status !== Image.Ready; anchors.centerIn: art; name: "terminal"; size: 23; ink: EnInk.fg3 }
            EnText { x: 54; y: 12; width: parent.width - 64; font.pixelSize: 12; color: EnInk.fg2; text: !app.of ? Hungry.apps.length === 0 ? "Leyendo" : "" : ({ qs: "Ryoku", quickshell: "Ryoku", "ryogami-live": "Fondo vivo", postgres: "PostgreSQL" })[app.of.name] || app.of.name.charAt(0).toUpperCase() + app.of.name.slice(1) }
            EnText { x: 54; y: 28; font.pixelSize: 16; font.weight: Font.Bold; font.features: { "tnum": 1 }; text: app.of ? root.gib(app.of.bytes) : "—" }
            EnLine { x: 14; y: 63; width: parent.width - 28; part: app.of ? app.of.bytes / Math.max(1, Hungry.apps[0].bytes) : 0 }
        }
    }
}
