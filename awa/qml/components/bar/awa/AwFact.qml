import QtQuick
import Lithic

// A small figure with its sign.
Rectangle {
    id: root
    property string icon: ""
    property string says: ""
    property bool alarm: false
    visible: says !== ""
    width: words.implicitWidth + 36
    height: 26
    radius: 13
    color: AwInk.ground
    Glyph { x: 9; anchors.verticalCenter: parent.verticalCenter; name: root.icon; size: 15; ink: root.alarm ? AwInk.amber : AwInk.sel }
    AwText { id: words; x: 27; anchors.verticalCenter: parent.verticalCenter; font.pixelSize: 12; font.weight: Font.DemiBold; font.features: { "tnum": 1 }; color: root.alarm ? AwInk.amber : AwInk.fg; text: root.says }
}
