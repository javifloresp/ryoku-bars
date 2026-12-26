import QtQuick

// A heading with a hairline to its note.
Item {
    id: root
    property string title: ""
    property string note: ""
    width: parent ? parent.width : 0
    height: 26
    EmText { id: name; anchors.verticalCenter: parent.verticalCenter; font.pixelSize: 17; text: root.title }
    Rectangle { x: name.width + 12; anchors.verticalCenter: parent.verticalCenter; width: Math.max(0, stamp.x - x - (stamp.text ? 12 : 0)); height: 1; color: EmInk.line }
    EmTag { id: stamp; anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter; text: root.note }
}
