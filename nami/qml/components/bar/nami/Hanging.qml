import QtQuick

// A shape that hangs from the top edge: square top, round bottom corners, and
// a fillet on each side where it meets the screen. Islands and popup panels
// are both drawn with it, so a panel reads as its island growing down.
Item {
    id: root
    property color color: "black"
    property real radius: 16
    property real flare: 12

    Rectangle {
        anchors.fill: parent
        color: root.color
        topLeftRadius: 0
        topRightRadius: 0
        bottomLeftRadius: Math.min(root.radius, height / 2, width / 2)
        bottomRightRadius: Math.min(root.radius, height / 2, width / 2)
    }
    Flare {
        anchors.right: parent.left
        anchors.top: parent.top
        size: Math.min(root.flare, root.height)
        color: root.color
        side: "left"
    }
    Flare {
        anchors.left: parent.right
        anchors.top: parent.top
        size: Math.min(root.flare, root.height)
        color: root.color
        side: "right"
    }
}
