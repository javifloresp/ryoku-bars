import QtQuick

// A window of the house: it comes down closed, and then its doors slide open.
// Closing plays it backwards.
Item {
    id: root
    property bool shown: false
    property real come: shown ? 1 : 0
    property real corner: 20
    default property alias content: page.data
    readonly property real drop: ease(come / 0.42)
    readonly property real gap: ease((come - 0.34) / 0.66)
    function ease(x) { x = Math.max(0, Math.min(1, x)); return 1 - Math.pow(1 - x, 3); }
    clip: drop < 1
    Behavior on come { NumberAnimation { duration: Prefs.ms(root.shown ? 620 : 420) } }

    Rectangle {
        y: -root.height * (1 - root.drop)
        width: root.width
        height: root.height
        visible: root.come > 0
        radius: root.corner
        color: SjInk.ground
        border { width: 1; color: Qt.alpha(SjInk.lift, 0.6) }
        Item { id: page; anchors.fill: parent; visible: root.gap > 0 }
        Doors { anchors.fill: parent; corner: root.corner; gap: root.gap }
    }
}
