import QtQuick

// The room of a section that has nothing yet: its blocks, each one
// [column, row, columns, rows] of a grid of twelve by twelve.
Item {
    id: root
    property var blocks: []
    property bool live: false
    property bool calm: false
    readonly property real gap: 12
    Repeater {
        model: root.blocks
        Rectangle {
            required property var modelData
            x: Math.round(modelData[0] * (root.width + root.gap) / 12)
            y: Math.round(modelData[1] * (root.height + root.gap) / 12)
            width: Math.round(modelData[2] * (root.width + root.gap) / 12 - root.gap)
            height: Math.round(modelData[3] * (root.height + root.gap) / 12 - root.gap)
            radius: 14
            color: AwInk.card
            Rectangle { x: 16; y: 18; width: Math.min(120, parent.width * 0.4); height: 10; radius: 5; color: AwInk.lift }
            Rectangle { x: 16; y: 38; width: Math.min(200, parent.width * 0.6); height: 8; radius: 4; color: AwInk.field; visible: parent.height > 64 }
        }
    }
}
