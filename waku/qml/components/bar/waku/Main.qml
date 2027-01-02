import QtQuick
import Quickshell
import Quickshell.Wayland
import shell.services as Ryoku

// Waku: a frame around the screen whose left side is the bar. Each side that
// opens a window has a surface that already has room for it, so nothing changes
// size while it moves. Four empty surfaces keep the windows inside the frame.
Item {
    id: root
    required property var modelData

    // the dock goes opposite to the bar unless you place it; the right side is the
    // control center's, so it stays at the bottom
    Component.onCompleted: Ryoku.Shells.activeBarEdge = "top"
    Connections {
        target: WkCall
        function onPanelAsked(key) {
            if (root.modelData === Quickshell.screens[0])
                stage.panel(key);
        }
    }

    component Side: PanelWindow {
        screen: root.modelData
        color: "transparent"
        exclusionMode: ExclusionMode.Ignore
        WlrLayershell.layer: WlrLayer.Top
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
        WlrLayershell.namespace: "waku-frame"
        mask: Region {}
    }
    component Keep: PanelWindow {
        screen: root.modelData
        color: "transparent"
        implicitWidth: 1
        implicitHeight: 1
        exclusionMode: ExclusionMode.Normal
        WlrLayershell.layer: WlrLayer.Bottom
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
        WlrLayershell.namespace: "waku-keep"
        mask: Region {}
    }

    Keep { anchors { left: true; top: true; bottom: true } exclusiveZone: Prefs.s.barWidth }
    Keep { anchors { right: true; top: true; bottom: true } exclusiveZone: Prefs.s.border }
    Keep { anchors { top: true; left: true; right: true } exclusiveZone: Prefs.s.border }
    Keep { anchors { bottom: true; left: true; right: true } exclusiveZone: Prefs.s.border }

    Side { anchors { top: true; left: true; right: true } implicitHeight: Prefs.s.border; Rectangle { anchors.fill: parent; color: WkInk.ground } }
    Side { anchors { bottom: true; left: true; right: true } implicitHeight: Prefs.s.border; Rectangle { anchors.fill: parent; color: WkInk.ground } }
    Stage { id: stage; board: board; center: center; seek: seek; tune: tune; exit: leave }

    Side {
        anchors { right: true; top: true; bottom: true }
        implicitWidth: center.width
        mask: Region {
            Region { x: center.box.x; y: center.box.y; width: center.shown ? center.box.width + Prefs.s.border : 0; height: center.box.height }
            Region { x: center.width - leave.width + leave.box.x; y: leave.box.y; width: leave.shown ? leave.box.width + Prefs.s.border : 0; height: leave.box.height }
        }
        Exit { id: leave; anchors.right: parent.right; height: parent.height }
        Center { id: center; height: parent.height; screenName: root.modelData ? root.modelData.name : "" }
        Rectangle { anchors { right: parent.right; top: parent.top; bottom: parent.bottom } width: Prefs.s.border; color: WkInk.ground }
        WkCorner { x: parent.width - Prefs.s.border - width; y: Prefs.s.border; rotation: 90 }
        WkCorner { x: parent.width - Prefs.s.border - width; y: parent.height - Prefs.s.border - height; rotation: 180 }
    }
    Side {
        anchors { top: true }
        implicitWidth: tune.width
        implicitHeight: tune.height
        mask: Region {
            Region { item: tune.edge }
            Region { x: tune.box.x; y: Prefs.s.border; width: tune.shown ? tune.box.width : 0; height: tune.box.height }
        }
        Dash { id: tune }
        Rectangle { anchors { left: parent.left; right: parent.right; top: parent.top } height: Prefs.s.border; color: WkInk.ground }
    }
    Side {
        anchors { bottom: true }
        implicitWidth: seek.width
        implicitHeight: seek.height
        // over a full-screen window, and with the keyboard, only while it searches
        WlrLayershell.layer: seek.popup !== "" ? WlrLayer.Overlay : WlrLayer.Top
        WlrLayershell.keyboardFocus: seek.finding ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
        mask: Region { x: seek.box.x; y: seek.box.y; width: seek.shown ? seek.box.width : 0; height: seek.box.height }
        Seek { id: seek; screenName: root.modelData ? root.modelData.name : "" }
        Rectangle { anchors { left: parent.left; right: parent.right; bottom: parent.bottom } height: Prefs.s.border; color: WkInk.ground }
    }

    PanelWindow {
        screen: root.modelData
        color: "transparent"
        anchors { left: true; top: true; bottom: true }
        implicitWidth: board.need
        exclusionMode: ExclusionMode.Ignore
        WlrLayershell.layer: WlrLayer.Top
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
        WlrLayershell.namespace: "waku-bar"
        mask: Region {
            Region { item: board.bar }
            Region { x: board.bar.width; y: board.box.y; width: board.shown ? board.box.width : 0; height: board.box.height }
        }
        Board {
            id: board
            anchors.fill: parent
            screenName: root.modelData ? root.modelData.name : ""
            centerOpen: center.shown
            tuneOpen: tune.shown
            exitOpen: leave.shown
            perfOpen: tune.shown && tune.tab === 2
        }
    }

    // hears the press outside that closes the window
    PanelWindow {
        screen: root.modelData
        visible: stage.listening
        color: "transparent"
        anchors { top: true; left: true; right: true; bottom: true }
        exclusionMode: ExclusionMode.Ignore
        WlrLayershell.layer: WlrLayer.Top
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
        WlrLayershell.namespace: "waku-outside"
        mask: Region {
            width: outside.width
            height: outside.height
            Region { width: board.bar.width; height: outside.height; intersection: Intersection.Subtract }
            Region { x: board.bar.width; y: board.box.y; width: board.shown ? board.box.width : 0; height: board.box.height; intersection: Intersection.Subtract }
            Region { x: outside.width - leave.width + leave.box.x; y: leave.box.y; width: leave.shown ? leave.box.width + Prefs.s.border : 0; height: leave.box.height; intersection: Intersection.Subtract }
            Region { x: outside.width - 460 - (outside.width - 460) / 2; width: 460; height: Prefs.s.border; intersection: Intersection.Subtract }
            Region { x: outside.width - center.width + center.box.x; y: center.box.y; width: center.shown ? center.box.width + Prefs.s.border : 0; height: center.box.height; intersection: Intersection.Subtract }
            Region { x: (outside.width - seek.width) / 2 + seek.box.x; y: outside.height - seek.height + seek.box.y; width: seek.shown ? seek.box.width : 0; height: seek.box.height + Prefs.s.border; intersection: Intersection.Subtract }
            Region { x: (outside.width - tune.width) / 2 + tune.box.x; width: tune.shown ? tune.box.width : 0; height: tune.box.height + Prefs.s.border; intersection: Intersection.Subtract }
        }
        MouseArea { id: outside; anchors.fill: parent; acceptedButtons: Qt.AllButtons; onPressed: stage.close() }
    }
}
