import QtQuick
import shell.services as Ryoku
import Lithic

// The machine: what each part carries now, then every disk.
Column {
    id: root
    spacing: 12
    onVisibleChanged: if (visible) Disks.refresh()

    function gib(bytes) {
        const g = bytes / 1073741824;
        return g >= 1000 ? (g / 1024).toFixed(1) + " TB" : Math.round(g) + " GB";
    }
    function rate(bps) { return bps >= 1048576 ? (bps / 1048576).toFixed(1) + " MB/s" : Math.round(bps / 1024) + " kB/s"; }

    component Part: Item {
        id: part
        property string icon: ""
        property string name: ""
        property string says: ""
        // below 0 there is no line
        property real load: -1
        property bool alarm: false
        width: root.width
        height: 34
        Glyph { anchors.verticalCenter: parent.verticalCenter; name: part.icon; size: 19; ink: part.alarm ? SjInk.amber : SjInk.fg2 }
        SjText { x: 34; anchors.verticalCenter: parent.verticalCenter; text: part.name }
        SjLine { visible: part.load >= 0; x: 128; width: parent.width - 128 - 124; anchors.verticalCenter: parent.verticalCenter; part: part.load; alarm: part.alarm }
        SjText { anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter; quiet: true; font.pixelSize: 13; text: part.says }
    }

    Column {
        Part {
            icon: "memory"; name: "Procesador"
            load: Ryoku.Sysinfo.cpu
            alarm: Ryoku.Sysinfo.cpu >= 0.9
            says: Math.round(Ryoku.Sysinfo.cpu * 100) + " %" + (Ryoku.Sysinfo.hasTemp ? " · " + Math.round(Ryoku.Sysinfo.tempC) + "°" : "")
        }
        Part {
            visible: Ryoku.StatsFeed.gpuAvailable
            icon: "developer_board"; name: "Gráfica"
            load: Ryoku.StatsFeed.gpuPct / 100
            alarm: Ryoku.StatsFeed.gpuPct >= 95
            says: Math.round(Ryoku.StatsFeed.gpuPct) + " %" + (Ryoku.StatsFeed.gpuTempC > 0 ? " · " + Math.round(Ryoku.StatsFeed.gpuTempC) + "°" : "")
        }
        Part {
            icon: "memory_alt"; name: "Memoria"
            load: Ryoku.Sysinfo.mem
            alarm: Ryoku.Sysinfo.mem >= 0.9
            says: Ryoku.Sysinfo.memUsedGiB.toFixed(1) + " de " + Math.round(Ryoku.Sysinfo.memTotalGiB) + " GB"
        }
        Part { icon: "lan"; name: "Red"; says: "Baja " + root.rate(Ryoku.StatsFeed.downBps) + " · sube " + root.rate(Ryoku.StatsFeed.upBps) }
    }
    SjHead { visible: Disks.disks.length > 0; title: "Discos"; note: String(Disks.disks.length) }
    Repeater {
        model: Disks.disks
        Column {
            id: disk
            required property var modelData
            width: root.width
            spacing: 5
            Item {
                width: parent.width
                height: 26
                SjText { anchors.verticalCenter: parent.verticalCenter; width: parent.width - side.width - 12; text: disk.modelData.model }
                Row {
                    id: side
                    anchors.right: parent.right
                    spacing: 14
                    SjText {
                        height: 26
                        verticalAlignment: Text.AlignVCenter
                        quiet: true
                        font.pixelSize: 12
                        text: disk.modelData.mounted
                            ? root.gib(disk.modelData.total - disk.modelData.used) + " libres de " + root.gib(disk.modelData.total)
                            : root.gib(disk.modelData.size) + " · sin montar"
                    }
                    SjPress { visible: !disk.modelData.mounted && disk.modelData.unmounted.length > 0; text: "Montar"; onClicked: disk.modelData.unmounted.forEach(p => Disks.mount(p.dev)) }
                }
            }
            SjLine { visible: disk.modelData.mounted; width: parent.width; part: disk.modelData.pct / 100; alarm: disk.modelData.pct >= 90 }
        }
    }
}
