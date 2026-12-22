import QtQuick
import Lithic

// A ruled head: the title, a hairline, and its place among the sections.
Item {
    id: root
    property string title: ""
    property string mark: ""
    width: parent ? parent.width : 0
    height: 28
    Label { id: name; typeRole: "section"; text: root.title }
    Rectangle {
        x: name.width + 13
        anchors.verticalCenter: parent.verticalCenter
        width: Math.max(0, stamp.x - x - 13)
        height: 1
        color: Lithic.vein
    }
    Label {
        id: stamp
        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
        typeRole: "monoSm"
        inkRole: "fg3"
        text: root.mark
    }
}
