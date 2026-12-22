import QtQuick
import Lithic

// A still tick ruler: 1 px every 8, every fifth taller, on a baseline.
Item {
    id: root
    implicitHeight: 8
    Repeater {
        model: Math.max(0, Math.floor(root.width / 8) + 1)
        Rectangle {
            required property int index
            x: index * 8
            y: root.height - 1 - height
            width: 1
            height: index % 5 ? 4 : 7
            color: Lithic.vein
        }
    }
    Rectangle { y: root.height - 1; width: root.width; height: 1; color: Lithic.vein }
}
