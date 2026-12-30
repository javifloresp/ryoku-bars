import QtQuick
import Quickshell
import Quickshell.Wayland
import shell.services as Ryoku
import Ryoku.Ui.Singletons

// Enban: a strip along the top, a record on the desktop, and one window that goes
// to whatever is asked for. None of the surfaces changes size while it moves.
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
        Bar { id: bar; width: parent.width; screenName: root.screenName; section: stage.section; onAsked: key => stage.ask(key) }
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
            dayFrom: bar.dayRect
            netFrom: bar.netRect
            covered: root.covered
            onMovingChanged: if (!moving) outside.visible = open
        }
    }
}
