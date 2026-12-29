import QtQuick
import Quickshell
import Quickshell.Wayland
import shell.services as Ryoku
import Ryoku.Ui.Singletons

// Awa: three loose pills at the top; the middle one grows into a window. Each has
// a surface that already has room for all it can be, so none changes size.
Item {
    id: root
    required property var modelData
    readonly property string screenName: modelData ? modelData.name : ""
    // from the edge to the island at its widest, less what is left between them
    readonly property real beside: Math.max(260, (modelData.width - island.most) / 2 - 22)

    Component.onCompleted: Ryoku.Shells.activeBarEdge = "top"
    Connections {
        target: AwCall
        function onPanelAsked(key) {
            if (root.modelData === Quickshell.screens[0])
                island.ask(key);
        }
    }

    component Piece: PanelWindow {
        screen: root.modelData
        color: "transparent"
        exclusionMode: ExclusionMode.Ignore
        WlrLayershell.layer: WlrLayer.Top
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
        WlrLayershell.namespace: "awa-pill"
    }

    // keeps the windows below the pills
    PanelWindow {
        screen: root.modelData
        color: "transparent"
        implicitHeight: 1
        anchors { top: true; left: true; right: true }
        exclusionMode: ExclusionMode.Normal
        exclusiveZone: Prefs.s.gap + Prefs.s.pillHeight
        WlrLayershell.layer: WlrLayer.Bottom
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
        WlrLayershell.namespace: "awa-keep"
        mask: Region {}
    }

    Piece {
        id: leftSide
        anchors { top: true; left: true }
        implicitWidth: Math.ceil(root.beside) + 30
        implicitHeight: Prefs.s.gap * 2 + Prefs.s.pillHeight
        mask: Region { item: left }
        LeftPill { id: left; room: root.beside; x: 10; y: Prefs.s.gap; screenName: root.screenName }
    }
    Piece {
        id: rightSide
        anchors { top: true; right: true }
        implicitWidth: Math.ceil(root.beside) + 30
        implicitHeight: Prefs.s.gap * 2 + Prefs.s.pillHeight
        mask: Region { item: right }
        RightPill { id: right; room: root.beside; x: parent.width - width - 10; y: Prefs.s.gap; section: island.section; onAsked: key => island.ask(key) }
    }
    // the drops of the bass, on a small surface of their own: they move while the
    // song plays, and the island's is large
    Piece {
        id: drops
        anchors { top: true }
        visible: Prefs.s.lava !== "off" && Prefs.s.showMusic && !Prefs.calm && Ryoku.Media.present
        implicitWidth: Math.min(root.modelData.width, 820)
        implicitHeight: Prefs.s.gap * 2 + Prefs.s.pillHeight + (Prefs.s.lava === "down" ? 100 : 0)
        WlrLayershell.namespace: "awa-lava"
        mask: Region {}
        Lava {
            readonly property real edge: (root.modelData.width - island.restWide) / 2 - 10
            anchors.fill: parent
            on: drops.visible && island.quiet && !island.covered && Ryoku.Media.playing
            down: Prefs.s.lava === "down"
            pillWide: island.restWide
            pillTall: Prefs.s.pillHeight
            pillTop: Prefs.s.gap
            roomLeft: edge - left.width
            roomRight: edge - right.width
        }
    }
    Piece {
        id: home
        // Under a full-screen window the compositor asks for no frames, and a surface
        // that was waiting for one does nothing more, not even come above it. So to
        // come above it is put up again.
        property bool again: false
        visible: !again
        Connections {
            target: island
            function onRaisedChanged() {
                if (!island.raised || !island.covered)
                    return;
                home.again = true;
                Qt.callLater(() => home.again = false);
            }
        }
        anchors { top: true }
        implicitWidth: island.needWide
        implicitHeight: island.needTall
        WlrLayershell.namespace: "awa-island"
        // over a full-screen window only while it has something to say
        WlrLayershell.layer: island.raised ? WlrLayer.Overlay : WlrLayer.Top
        WlrLayershell.keyboardFocus: island.open ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
        mask: Region {
            x: island.reach.x; y: island.reach.y; width: island.reach.width; height: island.reach.height
            Region { x: island.reachBelow.x; y: island.reachBelow.y; width: island.reachBelow.width; height: island.reachBelow.height }
        }
        Island {
            id: island
            screenName: root.screenName
            covered: Wm.outputHasFullscreen(root.screenName)
            roomWide: root.modelData.width
            roomTall: root.modelData.height
            // the big surface below comes and goes only when nothing moves
            onMovingChanged: if (!moving) outside.visible = open
        }
    }

    // hears the press outside that closes the window
    PanelWindow {
        id: outside
        screen: root.modelData
        visible: false
        color: "transparent"
        anchors { top: true; left: true; right: true; bottom: true }
        exclusionMode: ExclusionMode.Ignore
        WlrLayershell.layer: island.raised ? WlrLayer.Overlay : WlrLayer.Top
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
        WlrLayershell.namespace: "awa-outside"
        mask: Region {
            width: island.open ? area.width : 0
            height: island.open ? area.height : 0
            Region { x: left.x; y: left.y; width: left.width; height: left.height; intersection: Intersection.Subtract }
            Region { x: area.width - rightSide.width + right.x; y: right.y; width: right.width; height: right.height; intersection: Intersection.Subtract }
            Region { x: (area.width - island.width) / 2 + island.reach.x; y: island.reach.y; width: island.reach.width; height: island.reach.height; intersection: Intersection.Subtract }
            Region { x: (area.width - island.width) / 2 + island.reachBelow.x; y: island.reachBelow.y; width: island.reachBelow.width; height: island.reachBelow.height; intersection: Intersection.Subtract }
        }
        MouseArea { id: area; anchors.fill: parent; acceptedButtons: Qt.AllButtons; onPressed: island.close() }
    }
}
