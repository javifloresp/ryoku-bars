import QtQuick
import Quickshell
import Quickshell.Wayland
import shell.services as Ryoku

// Emaki: one sheet of paper that comes out of the top edge and burns with the
// sound. Its surface is as tall as the strip, so the fire repaints little, and
// it grows before a window opens. A second, empty surface hears the press
// outside that closes it.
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
        WlrLayershell.namespace: "emaki-bar"
        mask: Region {
            Region { item: board.strip }
            Region { item: board.clockFace }
            Region { item: board.shown ? board.sheet : null }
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
        WlrLayershell.namespace: "emaki-outside"
        mask: Region {
            width: outside.width
            height: outside.height
            Region { x: board.strip.x; width: board.strip.width; height: 44; intersection: Intersection.Subtract }
            Region { x: board.sheet.x; y: board.sheet.y; width: board.sheet.width; height: board.sheet.height; intersection: Intersection.Subtract }
            Region { x: board.clockFace.x; y: board.clockFace.y; width: board.clockFace.width; height: board.clockFace.height; intersection: Intersection.Subtract }
        }
        MouseArea { id: outside; anchors.fill: parent; acceptedButtons: Qt.AllButtons; onPressed: board.close() }
    }
}
