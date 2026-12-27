import QtQuick
import Quickshell
import Quickshell.Wayland
import shell.services as Ryoku

// Kizami: three engraved beams spliced near the top edge, and windows cut from the same
// stone that unfold under the module you press. Everything lives in one
// transparent layer as tall as the screen whose input mask is only the strip
// and the open window, so opening one never maps or resizes a surface.
Item {
    id: root
    required property var modelData

    Component.onCompleted: Ryoku.Shells.activeBarEdge = "top"
    Connections {
        target: AudioWatch
        function onPanelAsked(key) {
            if (root.modelData === Quickshell.screens[0])
                board.toggle(key);
        }
    }

    PanelWindow {
        id: win
        screen: root.modelData
        color: "transparent"
        anchors { top: true; left: true; right: true }
        implicitHeight: root.modelData ? root.modelData.height : 1440
        exclusionMode: ExclusionMode.Normal
        exclusiveZone: Prefs.s.topGap + board.plate.height
        // over a full-screen window, and with the keyboard, only while it searches
        WlrLayershell.layer: board.finding ? WlrLayer.Overlay : WlrLayer.Top
        WlrLayershell.keyboardFocus: board.finding ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
        WlrLayershell.namespace: "kizami-bar"

        mask: Region {
            Region { item: board.plate }
            Region { item: board.popup !== "" ? board.sheet : null }
            Region { item: board.shown ? board.scrim : null }
        }

        // frosts what is behind the bar and its window once they let it through;
        // upright pieces that stay inside the cuts and the steps
        BackgroundEffect.blurRegion: Prefs.s.opacity < 100 ? frost : null
        component Pane: Region {
            property Item of: null
            // measured from the right end instead
            property bool flip: false
            property real from: 0
            property real to: 0
            property real top: 0
            property real bottom: 0
            readonly property bool open: of !== null && of.visible && to > from && bottom > top
            x: of ? of.x + (flip ? of.width - to : from) : 0
            y: of ? of.y + top : 0
            width: open ? to - from : 0
            height: open ? bottom - top : 0
        }
        Region {
            id: frost
            readonly property Item bar: board.plate
            readonly property real j: board.joint
            readonly property Item sheet: board.sheet
            readonly property real h: sheet.height
            readonly property real tab: Math.round(sheet.width * sheet.tab)
            readonly property real low: Math.round(sheet.width * (1 - sheet.tab))
            readonly property real left: sheet.side < 0 ? 10 : 0
            readonly property real right: sheet.side > 0 ? 10 : 0
            // the raised middle
            Pane { of: frost.bar; from: frost.bar.width - frost.j; to: frost.j; bottom: 46 }
            Pane { of: frost.bar; from: frost.j; to: frost.j + 14; bottom: 38 }
            Pane { of: frost.bar; from: frost.j + 14; to: frost.j + 40; bottom: 19 }
            Pane { of: frost.bar; flip: true; from: frost.j; to: frost.j + 14; bottom: 38 }
            Pane { of: frost.bar; flip: true; from: frost.j + 14; to: frost.j + 40; bottom: 19 }
            // the right beam, and the left one
            Pane { of: frost.bar; from: frost.j + 7; to: frost.j + 25; top: 42; bottom: 56 }
            Pane { of: frost.bar; from: frost.j + 25; to: frost.j + 49; top: 23; bottom: 56 }
            Pane { of: frost.bar; from: frost.j + 49; to: frost.bar.width - 8; top: 10; bottom: 56 }
            Pane { of: frost.bar; from: frost.bar.width - 8; to: frost.bar.width - 1; top: 18; bottom: 48 }
            Pane { of: frost.bar; flip: true; from: frost.j + 7; to: frost.j + 25; top: 42; bottom: 56 }
            Pane { of: frost.bar; flip: true; from: frost.j + 25; to: frost.j + 49; top: 23; bottom: 56 }
            Pane { of: frost.bar; flip: true; from: frost.j + 49; to: frost.bar.width - 8; top: 10; bottom: 56 }
            Pane { of: frost.bar; flip: true; from: frost.bar.width - 8; to: frost.bar.width - 1; top: 18; bottom: 48 }
            // the window
            Pane { of: frost.sheet; from: 1; to: 8; top: frost.left + 8; bottom: frost.h - frost.right - 8 }
            Pane { of: frost.sheet; from: 8; to: frost.low; top: frost.left; bottom: frost.h - frost.right }
            Pane { of: frost.sheet; from: frost.low; to: frost.tab; bottom: frost.h }
            Pane { of: frost.sheet; from: frost.tab; to: frost.sheet.width - 8; top: frost.right; bottom: frost.h - frost.left }
            Pane { of: frost.sheet; from: frost.sheet.width - 8; to: frost.sheet.width - 1; top: frost.right + 8; bottom: frost.h - frost.left - 8 }
        }

        Board {
            id: board
            anchors.fill: parent
            screenName: root.modelData ? root.modelData.name : ""
        }
    }
}
