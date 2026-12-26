import QtQuick
import Quickshell
import Quickshell.Wayland
import shell.services as Ryoku

// Tsuki: a black hole in the middle of the top edge, with the modules in
// islands at each side. The surface is as tall as the hole and grows before a
// window opens. A second, empty surface hears the press outside that closes it.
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
        WlrLayershell.namespace: "tsuki-bar"
        mask: Region {
            Region { item: board.leftIsles }
            Region { item: board.rightIsles }
            Region { item: board.disc; shape: RegionShape.Ellipse }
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
        WlrLayershell.namespace: "tsuki-outside"
        mask: Region {
            width: outside.width
            height: outside.height
            Region { x: board.leftIsles.x; y: board.leftIsles.y; width: board.leftIsles.width; height: board.leftIsles.height; intersection: Intersection.Subtract }
            Region { x: board.rightIsles.x; y: board.rightIsles.y; width: board.rightIsles.width; height: board.rightIsles.height; intersection: Intersection.Subtract }
            Region { x: board.disc.x; y: board.disc.y; width: board.disc.width; height: board.disc.height; shape: RegionShape.Ellipse; intersection: Intersection.Subtract }
        }
        MouseArea { id: outside; anchors.fill: parent; acceptedButtons: Qt.AllButtons; onPressed: board.close() }
    }
}
