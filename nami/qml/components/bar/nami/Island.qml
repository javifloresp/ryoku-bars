import QtQuick
import Quickshell
import shell.services as Ryoku

// The centre island's content: the time (opens the calendar) and what is
// playing (opens the music panel).
Row {
    id: root
    signal clockClicked()
    signal mediaClicked()
    signal aiClicked()
    property string hotKey: ""

    readonly property var player: Ryoku.Media.present ? Ryoku.Media.player : null
    readonly property bool playing: Ryoku.Media.playing === true

    spacing: 2
    height: Math.max(20, Prefs.s.islandHeight - 8)

    SystemClock { id: clock; precision: SystemClock.Minutes }
    Component.onCompleted: ClaudeUsage.users += 1
    Component.onDestruction: ClaudeUsage.users -= 1

    Item {
        id: clockItem
        width: clockRow.implicitWidth + 20
        height: parent.height
        StateLayer {
            anchors.fill: parent
            hovered: ch.hovered || root.hotKey === "calendar"
            pressed: ct.pressed
        }
        Row {
            id: clockRow
            anchors.centerIn: parent
            spacing: 8
            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: Qt.formatTime(clock.date, "h:mm")
                color: Ryoku.Theme.onSurface
                font.family: Ryoku.Theme.fontPrimary
                font.pixelSize: 13
                font.weight: Font.DemiBold
                font.features: { "tnum": 1 }
            }
            Text {
                visible: Prefs.s.showDate
                anchors.verticalCenter: parent.verticalCenter
                text: Qt.formatDate(clock.date, "ddd d")
                color: Ryoku.Theme.onSurfaceVariant
                font.family: Ryoku.Theme.fontPrimary
                font.pixelSize: 12
                font.capitalization: Font.Capitalize
            }
        }
        HoverHandler { id: ch; cursorShape: Qt.PointingHandCursor }
        TapHandler { id: ct; onTapped: root.clockClicked() }
    }

    Item {
        visible: Prefs.s.showMusic && root.player !== null
        width: visible ? mediaRow.implicitWidth + 20 : 0
        height: parent.height
        StateLayer {
            anchors.fill: parent
            hovered: mh.hovered || root.hotKey === "music"
            pressed: mt.pressed
        }
        Row {
            id: mediaRow
            anchors.centerIn: parent
            spacing: 6
            Bars {
                anchors.verticalCenter: parent.verticalCenter
                visible: Prefs.s.islandBars
                count: 5
                height: 14
                running: visible && AudioWatch.sounding && parent.parent.visible
            }
            Glyph {
                anchors.verticalCenter: parent.verticalCenter
                visible: !Prefs.s.islandBars
                text: root.playing ? "graphic_eq" : "pause"
                size: 15
                color: Ryoku.Theme.primary
            }
            Text {
                anchors.verticalCenter: parent.verticalCenter
                width: Math.min(implicitWidth, 220)
                elide: Text.ElideRight
                text: root.player ? String(root.player.trackTitle || "") : ""
                color: Ryoku.Theme.onSurfaceVariant
                font.family: Ryoku.Theme.fontPrimary
                font.pixelSize: 12
            }
        }
        HoverHandler { id: mh; cursorShape: Qt.PointingHandCursor }
        TapHandler { id: mt; onTapped: root.mediaClicked() }
        WheelHandler {
            acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
            onWheel: event => {
                if (!root.player) return;
                if (event.angleDelta.y > 0) root.player.next(); else root.player.previous();
            }
        }
    }
    Item {
        visible: Prefs.s.showAi && ClaudeUsage.available
        width: visible ? aiRow.implicitWidth + 20 : 0
        height: parent.height
        readonly property real pct: ClaudeUsage.session ? Number(ClaudeUsage.session.pct) || 0 : 0
        StateLayer {
            anchors.fill: parent
            hovered: ah.hovered || root.hotKey === "ai"
            pressed: at.pressed
        }
        Row {
            id: aiRow
            anchors.centerIn: parent
            spacing: 5
            Glyph {
                anchors.verticalCenter: parent.verticalCenter
                text: "auto_awesome"
                size: 15
                filled: true
                color: parent.parent.pct >= ClaudeUsage.crit ? Ryoku.Theme.error
                    : parent.parent.pct >= ClaudeUsage.warn ? Ryoku.Theme.tertiary : Ryoku.Theme.primary
            }
            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: Math.round(parent.parent.pct) + "%"
                color: Ryoku.Theme.onSurfaceVariant
                font.family: Ryoku.Theme.fontPrimary
                font.pixelSize: 12
                font.features: { "tnum": 1 }
            }
        }
        HoverHandler { id: ah; cursorShape: Qt.PointingHandCursor }
        TapHandler { id: at; onTapped: root.aiClicked() }
    }
}
