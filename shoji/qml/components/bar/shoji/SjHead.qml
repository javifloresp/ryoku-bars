import QtQuick

// A heading, with its note at the other end.
Item {
    id: root
    property string title: ""
    property string note: ""
    width: parent ? parent.width : 0
    height: 26
    SjText { anchors.verticalCenter: parent.verticalCenter; font.pixelSize: 16; font.weight: Font.DemiBold; text: root.title }
    SjTag { anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter; text: root.note }
}
