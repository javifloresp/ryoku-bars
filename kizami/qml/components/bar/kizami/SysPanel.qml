import QtQuick
import shell.services as Ryoku
import Lithic

// The machine: processor, graphics, memory and network with their last
// minutes, then each disk.
Column {
    id: root
    readonly property var gfx: Ryoku.StatsFeed.graphics
    property var memHistory: []
    spacing: 13

    onVisibleChanged: if (visible) Disks.refresh()

    // Sysinfo keeps no memory history; one sample every 2 s, like the others
    Timer {
        interval: 2000
        running: Ryoku.Sysinfo.active
        repeat: true
        onTriggered: root.memHistory = root.memHistory.slice(-47).concat(Ryoku.Sysinfo.mem)
    }

    function gib(bytes) {
        const g = bytes / 1073741824;
        return g >= 1000 ? (g / 1024).toFixed(1) + " TB" : Math.round(g) + " GB";
    }
    function rate(bps) {
        return bps >= 1048576 ? (bps / 1048576).toFixed(1) + " MB/s" : Math.round(bps / 1024) + " kB/s";
    }

    component Cell: Column {
        property alias tag: tagLine.text
        property string value: ""
        property string detail: ""
        property alias values: chart.values
        property alias maximum: chart.maximum
        property bool hot: false
        width: (root.width - 21) / 2
        spacing: 4
        Tag { id: tagLine; width: parent.width }
        Row {
            spacing: 6
            Text {
                text: parent.parent.value
                color: parent.parent.hot ? Lithic.amber : Lithic.fg
                font.family: Lithic.font.sans
                font.pixelSize: 21
                font.weight: Font.Bold
                font.features: { "tnum": 1 }
                renderType: Text.NativeRendering
            }
            Label { anchors.bottom: parent.bottom; anchors.bottomMargin: 3; typeRole: "caption"; inkRole: "fg2"; numeric: true; text: parent.parent.detail }
        }
        EngravedChart {
            id: chart
            width: parent.width
            height: 48
            minimum: 0
            maximum: 1
            emptyText: "Midiendo…"
            lineInk: parent.hot ? Lithic.amber : Lithic.fg
        }
    }

    Heading { title: "Este equipo"; mark: "01/02" }
    Grid {
        width: parent.width
        columns: 2
        columnSpacing: 21
        rowSpacing: 21
        Cell {
            tag: "Procesador"
            value: Math.round(Ryoku.Sysinfo.cpu * 100) + " %"
            detail: Ryoku.Sysinfo.hasTemp ? Math.round(Ryoku.Sysinfo.tempC) + "°" : ""
            values: Ryoku.Sysinfo.cpuHistory
            hot: Ryoku.Sysinfo.cpu >= 0.9
        }
        Cell {
            visible: Ryoku.StatsFeed.gpuAvailable
            tag: root.gfx && root.gfx.gpuName ? root.gfx.gpuName : "Gráfica"
            value: Math.round(Ryoku.StatsFeed.gpuPct) + " %"
            detail: [Ryoku.StatsFeed.gpuTempC > 0 ? Math.round(Ryoku.StatsFeed.gpuTempC) + "°" : "",
                Ryoku.StatsFeed.gpuPowerW > 0 ? Math.round(Ryoku.StatsFeed.gpuPowerW) + " W" : ""].filter(s => s).join(" · ")
            values: Object.values(Ryoku.StatsFeed.gpuHistories)[0] || []
            hot: Ryoku.StatsFeed.gpuPct >= 90
        }
        Cell {
            tag: "Memoria"
            value: Math.round(Ryoku.Sysinfo.mem * 100) + " %"
            detail: Ryoku.Sysinfo.memUsedGiB.toFixed(1) + " de " + Math.round(Ryoku.Sysinfo.memTotalGiB) + " GB"
            values: root.memHistory
            hot: Ryoku.Sysinfo.mem >= 0.9
        }
        Cell {
            tag: "Red"
            value: root.rate(Ryoku.StatsFeed.downBps)
            detail: "↑ " + root.rate(Ryoku.StatsFeed.upBps)
            values: Ryoku.StatsFeed.netDownHist || []
            maximum: Math.max(65536, ...(Ryoku.StatsFeed.netDownHist || []))
        }
    }

    Item { width: 1; height: 8 }
    Heading { visible: Disks.disks.length > 0; title: "Discos"; mark: "02/02" }
    Repeater {
        model: Disks.disks
        Column {
            id: disk
            required property var modelData
            width: root.width
            spacing: 6
            Item {
                width: parent.width
                height: 20
                Label {
                    anchors.verticalCenter: parent.verticalCenter
                    width: parent.width - side.width - 13
                    typeRole: "body"
                    text: disk.modelData.model
                }
                Row {
                    id: side
                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 13
                    Label {
                        anchors.verticalCenter: parent.verticalCenter
                        typeRole: "monoSm"
                        inkRole: "fg2"
                        numeric: true
                        text: disk.modelData.mounted
                            ? root.gib(disk.modelData.total - disk.modelData.used) + " libres de " + root.gib(disk.modelData.total)
                            : root.gib(disk.modelData.size) + " · sin montar"
                    }
                    Plaque {
                        visible: !disk.modelData.mounted && disk.modelData.unmounted.length > 0
                        anchors.verticalCenter: parent.verticalCenter
                        small: true
                        kind: "line"
                        text: "Montar"
                        onClicked: disk.modelData.unmounted.forEach(p => Disks.mount(p.dev))
                    }
                }
            }
            BladeMeter { visible: disk.modelData.mounted; width: parent.width; value: disk.modelData.pct / 100 }
        }
    }
}
