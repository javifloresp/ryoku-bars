import QtQuick
import Quickshell
import Quickshell.Wayland
import shell.services as Ryoku
import Ryoku.Ui.Singletons

// Enban: a strip along the top, a record on the desktop, one window that goes to
// whatever is asked for, and the notices on the right. None of the surfaces changes size while it moves.
Item {
    id: root
    required property var modelData
    readonly property string screenName: modelData ? modelData.name : ""
    // some window lies over the desktop
    readonly property bool covered: {
        const mine = Array.from(Wm.workspaces || []).filter(w => w.active === true && (!w.output || String(w.output) === screenName));
        return mine.some(w => w.occupied === true || Number(w.windows) > 0);
    }

    Component.onCompleted: Ryoku.Shells.activeBarEdge = "top"
    Connections {
        target: EnCall
        function onPanelAsked(key) {
            if (root.modelData === Quickshell.screens[0])
                stage.ask(key);
        }
    }
    // the launcher comes up alone
    Connections {
        target: EnFind
        function onOpened(name) {
            if (name === root.screenName)
                stage.close();
        }
    }

    component Surface: PanelWindow {
        screen: root.modelData
        color: "transparent"
        exclusionMode: ExclusionMode.Ignore
        WlrLayershell.layer: WlrLayer.Top
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
    }

    Surface {
        id: desk
        anchors { top: true; left: true }
        // room for the rays around it
        readonly property real room: Prefs.rays
        margins { left: Prefs.s.discX - room; top: bar.height + Prefs.s.discY - room }
        implicitWidth: Prefs.s.discSize + room * 2
        implicitHeight: implicitWidth
        WlrLayershell.layer: WlrLayer.Bottom
        WlrLayershell.namespace: "enban-disc"
        mask: Region { item: spot; shape: RegionShape.Ellipse }
        Item {
            id: spot
            anchors.centerIn: parent
            width: Prefs.s.discSize
            height: width
            visible: stage.grounded
            Disc { anchors.centerIn: parent; scale: parent.width / face; shown: stage.grounded }
            HoverHandler { cursorShape: Qt.PointingHandCursor }
            TapHandler { onTapped: stage.ask("music") }
        }
    }
    // under the windows, and every press goes through it
    Surface {
        visible: Prefs.s.waves
        anchors { left: true; right: true; bottom: true }
        implicitHeight: waves.implicitHeight
        WlrLayershell.layer: WlrLayer.Bottom
        WlrLayershell.namespace: "enban-waves"
        mask: Region {}
        Waves { id: waves; anchors.fill: parent; screenName: root.screenName }
    }
    Surface {
        anchors { top: true; left: true; right: true }
        implicitHeight: bar.height
        exclusionMode: ExclusionMode.Normal
        exclusiveZone: bar.height
        WlrLayershell.namespace: "enban-bar"
        Bar { id: bar; width: parent.width; screenName: root.screenName; section: stage.section; via: stage.via; hidden: Wm.outputHasFullscreen(root.screenName) === true; onAsked: (key, via) => stage.ask(key, via) }
    }
    // the place where one notice takes its press
    component Hole: Region {
        property int i
        readonly property rect r: cards.reach[i] || Qt.rect(0, 0, 0, 0)
        x: r.x
        y: r.y
        width: r.width
        height: r.height
    }

    // hears the press outside that closes the window; it comes and goes only when
    // nothing moves
    Surface {
        id: outside
        visible: false
        anchors { top: true; left: true; right: true; bottom: true }
        WlrLayershell.namespace: "enban-outside"
        mask: Region {
            y: bar.height
            width: stage.open ? area.width : 0
            height: stage.open ? area.height - bar.height : 0
            Region { x: stage.reach.x; y: stage.reach.y; width: stage.reach.width; height: stage.reach.height; intersection: Intersection.Subtract }
        }
        MouseArea { id: area; anchors.fill: parent; acceptedButtons: Qt.AllButtons; onPressed: stage.close() }
    }
    Surface {
        anchors { top: true; left: true; right: true }
        implicitHeight: stage.needTall
        WlrLayershell.keyboardFocus: stage.open ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
        WlrLayershell.namespace: "enban-stage"
        mask: Region { x: stage.reach.x; y: stage.reach.y; width: stage.reach.width; height: stage.reach.height }
        Stage {
            id: stage
            roomWide: root.modelData.width
            barTall: bar.height
            signs: bar.places
            covered: root.covered
            onMovingChanged: if (!moving) outside.visible = open
        }
    }
    // What shows over everything, a full-screen window too. There it is only up while
    // it has something to say, so the window has the screen for itself; and it is
    // taken down a while after the last frame, because Qt crashes if a surface goes
    // with something still on its way to it.
    component Above: Surface {
        id: above
        property bool busy: false
        readonly property bool needed: busy || Wm.outputHasFullscreen(root.screenName) !== true
        property bool up: true
        onNeededChanged: if (needed) { rest.stop(); up = true; } else rest.restart()
        property Timer rest: Timer { interval: 500; onTriggered: above.up = false }
        visible: up
        WlrLayershell.layer: WlrLayer.Overlay
    }
    Above {
        busy: cards.busy
        anchors { top: true; right: true }
        // room for the column at the side of an open window
        implicitWidth: Math.min(root.modelData.width, 1060)
        implicitHeight: root.modelData.height
        WlrLayershell.namespace: "enban-notices"
        mask: Region {
            Hole { i: 0 } Hole { i: 1 } Hole { i: 2 } Hole { i: 3 } Hole { i: 4 } Hole { i: 5 } Hole { i: 6 } Hole { i: 7 }
        }
        Cards {
            id: cards
            // what the surface asks for, not what it has: it takes its size as the
            // first card makes it come up, and that card is already being placed
            width: Math.min(root.modelData.width, 1060)
            height: root.modelData.height
            screenName: root.screenName
            from: bar.height + 10
            until: height - 60
            avoid: stage.open ? Qt.rect(stage.reach.x - root.modelData.width + width, stage.reach.y, stage.reach.width, stage.reach.height) : Qt.rect(0, 0, 0, 0)
        }
    }
    // the volume, the microphone and the brightness, for a moment; no press is for it
    Above {
        busy: pill.busy
        anchors { top: true }
        implicitWidth: pill.width + 40
        implicitHeight: stage.needTall + 70
        WlrLayershell.namespace: "enban-level"
        mask: Region {}
        LevelPill {
            id: pill
            x: 20
            from: bar.height + 10
            hushed: stage.section === "music"
            avoid: stage.open ? Qt.rect(stage.reach.x - (root.modelData.width - width) / 2 + x, stage.reach.y, stage.reach.width, stage.reach.height) : Qt.rect(0, 0, 0, 0)
        }
    }
}
