import QtQuick
import Quickshell
import Quickshell.Wayland
import shell.services as Ryoku

// Shoji: a dark frame along the top edge, with the modules as panes and a
// lattice that lights up with the sound. The surface is as tall as the bar and
// grows before a window opens. A second, empty surface hears the press outside
// that closes it.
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
        screen: root.modelData
        color: "transparent"
        anchors { top: true; left: true; right: true }
        implicitHeight: board.need
        exclusionMode: ExclusionMode.Normal
        exclusiveZone: 44
        // over a full-screen window, and with the keyboard, only while it searches
        WlrLayershell.layer: board.finding ? WlrLayer.Overlay : WlrLayer.Top
        WlrLayershell.keyboardFocus: board.finding ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
        WlrLayershell.namespace: "shoji-bar"
        mask: Region {
            Region { item: board.rail }
            Region { item: board.shown ? board.sheet : null }
        }
        // frosts what is behind the frame, in pieces that stay inside its round ends
        BackgroundEffect.blurRegion: Region {
            Region { x: board.rail.x + 1; y: board.rail.y + 12; width: board.rail.width - 2; height: board.rail.height - 24 }
            Region { x: board.rail.x + 6; y: board.rail.y + 5; width: board.rail.width - 12; height: board.rail.height - 10 }
            Region { x: board.rail.x + 14; y: board.rail.y; width: board.rail.width - 28; height: board.rail.height }
        }
        Board {
            id: board
            anchors.fill: parent
            screenName: root.modelData ? root.modelData.name : ""
            screenHeight: root.modelData ? root.modelData.height : 1440
        }
    }

    PanelWindow {
        screen: root.modelData
        visible: board.shown
        color: "transparent"
        anchors { top: true; left: true; right: true; bottom: true }
        exclusionMode: ExclusionMode.Ignore
        WlrLayershell.layer: WlrLayer.Top
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
        WlrLayershell.namespace: "shoji-outside"
        mask: Region {
            width: outside.width
            height: outside.height
            Region { x: board.rail.x; y: board.rail.y; width: board.rail.width; height: board.rail.height; intersection: Intersection.Subtract }
            Region { x: board.sheet.x; y: board.sheet.y; width: board.sheet.width; height: board.sheet.height; intersection: Intersection.Subtract }
        }
        MouseArea { id: outside; anchors.fill: parent; acceptedButtons: Qt.AllButtons; onPressed: board.close() }
    }
}
