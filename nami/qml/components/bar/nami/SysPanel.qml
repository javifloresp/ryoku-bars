import QtQuick
import shell.services as Ryoku

// The machine at a glance: processor, memory, graphics card, and each disk.
Item {
    id: root
    implicitWidth: 380
    implicitHeight: col.implicitHeight

    readonly property var gfx: Ryoku.StatsFeed.graphics

    onVisibleChanged: {
        Ryoku.StatsFeed.setActive(root, visible);
        Ryoku.Sysinfo.setActive(root, visible);
        if (visible) Disks.refresh();
    }
    Component.onDestruction: { Ryoku.StatsFeed.setActive(root, false); Ryoku.Sysinfo.setActive(root, false); }

    function gib(bytes) {
        const g = bytes / 1073741824;
        return g >= 1000 ? (g / 1024).toFixed(1) + " TB" : Math.round(g) + " GB";
    }
    function levelColor(pct) {
        return pct >= 90 ? Ryoku.Theme.error : pct >= 75 ? Ryoku.Theme.tertiary : Ryoku.Theme.primary;
    }

    component Meter: Column {
        property string icon: ""
        property string title: ""
        property string detail: ""
        property real pct: 0
        width: col.width
        spacing: 6
        Row {
            width: parent.width
            spacing: 8
            Glyph { anchors.verticalCenter: parent.verticalCenter; text: parent.parent.icon; size: 17; color: Ryoku.Theme.onSurfaceVariant }
            Text {
                anchors.verticalCenter: parent.verticalCenter
                width: parent.width - 33 - pctLabel.implicitWidth
                elide: Text.ElideRight
                text: parent.parent.title + (parent.parent.detail ? "  ·  " + parent.parent.detail : "")
                color: Ryoku.Theme.onSurface
                font.family: Ryoku.Theme.fontPrimary
                font.pixelSize: 13
            }
            Text {
                id: pctLabel
                anchors.verticalCenter: parent.verticalCenter
                text: Math.round(parent.parent.pct) + " %"
                color: root.levelColor(parent.parent.pct)
                font.family: Ryoku.Theme.fontPrimary
                font.pixelSize: 13
                font.weight: Font.DemiBold
                font.features: { "tnum": 1 }
            }
        }
        Rectangle {
            width: parent.width
            height: 8
            radius: 4
            color: Prefs.card
            Rectangle {
                height: parent.height
                radius: 4
                width: Math.max(parent.parent.pct > 0 ? height : 0, parent.width * Math.min(1, parent.parent.pct / 100))
                color: root.levelColor(parent.parent.pct)
                Behavior on width { NumberAnimation { duration: Motion.spatialMs; easing.type: Easing.BezierSpline; easing.bezierCurve: Motion.spatial } }
            }
        }
    }

    component Heading: Text {
        color: Ryoku.Theme.onSurfaceVariant
        font.family: Ryoku.Theme.fontPrimary
        font.pixelSize: 11
        font.weight: Font.DemiBold
        font.letterSpacing: 0.6
        font.capitalization: Font.AllUppercase
        topPadding: 4
    }

    Column {
        id: col
        width: parent.width
        spacing: 12

        Text {
            text: "Sistema"
            color: Ryoku.Theme.onSurface
            font.family: Ryoku.Theme.fontPrimary
            font.pixelSize: 16
            font.weight: Font.DemiBold
        }

        Meter {
            icon: "memory"
            title: "Procesador"
            detail: Ryoku.Sysinfo.hasTemp ? Math.round(Ryoku.Sysinfo.tempC) + "°" : ""
            pct: Ryoku.Sysinfo.cpu * 100
        }
        Meter {
            icon: "speed"
            title: "Memoria"
            detail: Ryoku.Sysinfo.memUsedGiB.toFixed(1) + " de " + Math.round(Ryoku.Sysinfo.memTotalGiB) + " GB"
            pct: Ryoku.Sysinfo.mem * 100
        }

        Heading { text: root.gfx && root.gfx.gpuName ? root.gfx.gpuName : "Gráfica"; visible: Ryoku.StatsFeed.gpuAvailable }
        Meter {
            visible: Ryoku.StatsFeed.gpuAvailable
            icon: "developer_board"
            title: "Uso"
            detail: [Ryoku.StatsFeed.gpuTempC > 0 ? Math.round(Ryoku.StatsFeed.gpuTempC) + "°" : "",
                     Ryoku.StatsFeed.gpuPowerW > 0 ? Math.round(Ryoku.StatsFeed.gpuPowerW) + " W" : ""].filter(s => s).join("  ·  ")
            pct: Ryoku.StatsFeed.gpuPct
        }
        Meter {
            visible: Ryoku.StatsFeed.gpuAvailable && root.gfx && root.gfx.gpuMemoryAvailable && root.gfx.gpuMemoryTotalGiB > 0
            icon: "view_in_ar"
            title: "Memoria de video"
            detail: root.gfx ? root.gfx.gpuMemoryUsedGiB.toFixed(1) + " de " + Math.round(root.gfx.gpuMemoryTotalGiB) + " GB" : ""
            pct: root.gfx && root.gfx.gpuMemoryTotalGiB > 0 ? root.gfx.gpuMemoryUsedGiB / root.gfx.gpuMemoryTotalGiB * 100 : 0
        }

        Heading { text: "Discos"; visible: Disks.disks.length > 0 }
        Repeater {
            model: Disks.disks
            Column {
                id: disk
                required property var modelData
                width: col.width
                spacing: 6

                Meter {
                    visible: disk.modelData.mounted
                    icon: disk.modelData.tran === "nvme" ? "memory_alt" : "hard_drive"
                    title: disk.modelData.model
                    detail: root.gib(disk.modelData.total - disk.modelData.used) + " libres de " + root.gib(disk.modelData.total)
                    pct: disk.modelData.pct
                }
                // what lives on it
                Text {
                    visible: disk.modelData.mounted
                    width: parent.width
                    leftPadding: 25
                    elide: Text.ElideRight
                    text: disk.modelData.parts.map(p => p.mount + " " + Math.round(p.used / Math.max(1, p.total) * 100) + " %").join("   ·   ")
                    color: Ryoku.Theme.outline
                    font.family: Ryoku.Theme.fontPrimary
                    font.pixelSize: 11
                }
                // a disk with nothing mounted: name, size, and a way to mount it
                Row {
                    visible: !disk.modelData.mounted
                    width: parent.width
                    spacing: 8
                    Glyph { anchors.verticalCenter: parent.verticalCenter; text: "hard_drive"; size: 17; color: Ryoku.Theme.outline }
                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        width: parent.width - 33 - mountBtn.width
                        elide: Text.ElideRight
                        text: disk.modelData.model + "  ·  " + root.gib(disk.modelData.size) + "  ·  sin montar"
                        color: Ryoku.Theme.onSurfaceVariant
                        font.family: Ryoku.Theme.fontPrimary
                        font.pixelSize: 13
                    }
                    Rectangle {
                        id: mountBtn
                        anchors.verticalCenter: parent.verticalCenter
                        width: mountText.implicitWidth + 20
                        height: 26
                        radius: 13
                        color: Prefs.card
                        StateLayer { anchors.fill: parent; hovered: mbh.hovered; pressed: mbt.pressed }
                        Text {
                            id: mountText
                            anchors.centerIn: parent
                            text: "Montar"
                            color: Ryoku.Theme.primary
                            font.family: Ryoku.Theme.fontPrimary
                            font.pixelSize: 12
                            font.weight: Font.DemiBold
                        }
                        HoverHandler { id: mbh; cursorShape: Qt.PointingHandCursor }
                        TapHandler {
                            id: mbt
                            onTapped: disk.modelData.unmounted.forEach(p => Disks.mount(p.dev))
                        }
                    }
                }
                Text {
                    visible: !disk.modelData.mounted && disk.modelData.unmounted.length > 0
                    leftPadding: 25
                    text: disk.modelData.unmounted.map(p => p.label + " (" + p.fs + ")").join(", ")
                    color: Ryoku.Theme.outline
                    font.family: Ryoku.Theme.fontPrimary
                    font.pixelSize: 11
                }
            }
        }
    }
}
