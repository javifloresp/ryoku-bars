import QtQuick
import Lithic

// Four corner ticks that register a picture.
Item {
    id: root
    property real arm: 10
    property color ink: Lithic.fg3
    Repeater {
        model: 4
        Item {
            required property int index
            readonly property bool east: index % 2 === 1
            readonly property bool south: index > 1
            anchors.fill: parent
            Rectangle { x: parent.east ? root.width - root.arm : 0; y: parent.south ? root.height - 1 : 0; width: root.arm; height: 1; color: root.ink }
            Rectangle { x: parent.east ? root.width - 1 : 0; y: parent.south ? root.height - root.arm : 0; width: 1; height: root.arm; color: root.ink }
        }
    }
}
