import QtQuick

// A heading in the middle, where the circle is widest, with its note beside it.
Item {
    id: root
    property string title: ""
    property string note: ""
    width: parent ? parent.width : 0
    height: 26
    Row {
        anchors.centerIn: parent
        spacing: 8
        TsText { id: name; font.pixelSize: 16; font.weight: Font.DemiBold; text: root.title }
        TsText { visible: text !== ""; anchors.baseline: name.baseline; quiet: true; font.pixelSize: 12; text: root.note }
    }
}
