import QtQuick
import shell.services as Ryoku

// Processor, graphics card and system disk in one group; click opens the
// system panel. Each part follows its own switch in Nami's settings.
Item {
    id: root
    signal activated()
    property bool hot: false

    readonly property bool anyShown: Prefs.s.showSystem || (Prefs.s.showGpu && Ryoku.StatsFeed.gpuAvailable)
        || (Prefs.s.showDisk && Disks.main !== null)
    visible: anyShown
    implicitWidth: anyShown ? row.implicitWidth + 16 : 0
    implicitHeight: Math.max(20, Prefs.s.islandHeight - 8)

    Component.onCompleted: { Ryoku.Sysinfo.setActive(root, true); Ryoku.StatsFeed.setActive(root, Prefs.s.showGpu); Disks.users += 1; }
    Component.onDestruction: { Ryoku.Sysinfo.setActive(root, false); Ryoku.StatsFeed.setActive(root, false); Disks.users -= 1; }
    Connections {
        target: Prefs.s
        function onShowGpuChanged() { Ryoku.StatsFeed.setActive(root, Prefs.s.showGpu); }
    }

    StateLayer { anchors.fill: parent; hovered: h.hovered || root.hot; pressed: t.pressed }

    component Chip: Row {
        property string icon: ""
        property string label: ""
        property color tint: Ryoku.Theme.onSurfaceVariant
        spacing: 4
        Glyph { anchors.verticalCenter: parent.verticalCenter; text: parent.icon; size: 15; color: parent.tint }
        Text {
            anchors.verticalCenter: parent.verticalCenter
            text: parent.label
            color: Ryoku.Theme.onSurface
            font.family: Ryoku.Theme.fontPrimary
            font.pixelSize: 12
            font.features: { "tnum": 1 }
        }
    }

    Row {
        id: row
        anchors.centerIn: parent
        spacing: 12
        Chip {
            visible: Prefs.s.showSystem
            icon: "memory"
            label: Math.round(Ryoku.Sysinfo.cpu * 100) + "%" + (Ryoku.Sysinfo.hasTemp ? "  " + Math.round(Ryoku.Sysinfo.tempC) + "°" : "")
        }
        Chip {
            visible: Prefs.s.showGpu && Ryoku.StatsFeed.gpuAvailable
            icon: "developer_board"
            label: Math.round(Ryoku.StatsFeed.gpuPct) + "%" + (Ryoku.StatsFeed.gpuTempC > 0 ? "  " + Math.round(Ryoku.StatsFeed.gpuTempC) + "°" : "")
        }
        Repeater {
            model: !Prefs.s.showDisk ? []
                : Prefs.s.diskBar === "all" ? Disks.mounted
                : (Disks.main ? [Disks.main] : [])
            Chip {
                required property var modelData
                icon: "hard_drive"
                label: (Prefs.s.diskBar === "all" && Disks.mounted.length > 1 ? Disks.shortName(modelData) + " " : "")
                    + Math.round(modelData.pct) + "%"
                tint: modelData.pct >= 90 ? Ryoku.Theme.error : Ryoku.Theme.onSurfaceVariant
            }
        }
    }

    HoverHandler { id: h; cursorShape: Qt.PointingHandCursor }
    TapHandler { id: t; onTapped: root.activated() }
}
