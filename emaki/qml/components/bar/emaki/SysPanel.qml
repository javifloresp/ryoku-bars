import QtQuick
import shell.services as Ryoku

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
        property string kanji: ""
        property string name: ""
        property string says: ""
        // below 0 there is no line
        property real load: -1
        property bool alarm: false
        width: root.width
        height: 34
        EmKanji { anchors.verticalCenter: parent.verticalCenter; font.pixelSize: 19; text: part.kanji; color: part.alarm ? EmInk.alarm : EmInk.ink }
        EmText { x: 34; anchors.verticalCenter: parent.verticalCenter; text: part.name }
        EmLine { visible: part.load >= 0; x: 128; width: parent.width - 128 - 124; anchors.verticalCenter: parent.verticalCenter; part: part.load; alarm: part.alarm }
        EmText { anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter; quiet: true; font.pixelSize: 13; text: part.says }
    }

    Column {
        Part {
            kanji: "算"; name: "Procesador"
            load: Ryoku.Sysinfo.cpu
            alarm: Ryoku.Sysinfo.cpu >= 0.9
            says: Math.round(Ryoku.Sysinfo.cpu * 100) + " %" + (Ryoku.Sysinfo.hasTemp ? " · " + Math.round(Ryoku.Sysinfo.tempC) + "°" : "")
        }
        Part {
            visible: Ryoku.StatsFeed.gpuAvailable
            kanji: "画"; name: "Gráfica"
            load: Ryoku.StatsFeed.gpuPct / 100
            alarm: Ryoku.StatsFeed.gpuPct >= 95
            says: Math.round(Ryoku.StatsFeed.gpuPct) + " %" + (Ryoku.StatsFeed.gpuTempC > 0 ? " · " + Math.round(Ryoku.StatsFeed.gpuTempC) + "°" : "")
        }
        Part {
            kanji: "憶"; name: "Memoria"
            load: Ryoku.Sysinfo.mem
            alarm: Ryoku.Sysinfo.mem >= 0.9
            says: Ryoku.Sysinfo.memUsedGiB.toFixed(1) + " de " + Math.round(Ryoku.Sysinfo.memTotalGiB) + " GB"
        }
        Part { kanji: "網"; name: "Red"; says: "Baja " + root.rate(Ryoku.StatsFeed.downBps) + " · sube " + root.rate(Ryoku.StatsFeed.upBps) }
    }
    EmHead { visible: Disks.disks.length > 0; title: "Discos"; note: String(Disks.disks.length) }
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
                EmText { anchors.verticalCenter: parent.verticalCenter; width: parent.width - side.width - 12; text: disk.modelData.model }
                Row {
                    id: side
                    anchors.right: parent.right
                    spacing: 14
                    EmText {
                        height: 26
                        verticalAlignment: Text.AlignVCenter
                        quiet: true
                        font.pixelSize: 12
                        text: disk.modelData.mounted
                            ? root.gib(disk.modelData.total - disk.modelData.used) + " libres de " + root.gib(disk.modelData.total)
                            : root.gib(disk.modelData.size) + " · sin montar"
                    }
                    EmPress { visible: !disk.modelData.mounted && disk.modelData.unmounted.length > 0; text: "Montar"; onClicked: disk.modelData.unmounted.forEach(p => Disks.mount(p.dev)) }
                }
            }
            EmLine { visible: disk.modelData.mounted; width: parent.width; part: disk.modelData.pct / 100; alarm: disk.modelData.pct >= 90 }
        }
    }
}
