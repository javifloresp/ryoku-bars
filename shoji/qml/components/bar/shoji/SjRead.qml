import QtQuick

// A name in small capitals over its value.
Column {
    id: root
    property string tag: ""
    property string value: ""
    property bool alarm: false
    property bool hot: false
    property color ink: SjInk.fg
    property color faint: SjInk.fg3
    // widest the value may get; 0 lets it be
    property real most: 0
    readonly property real wide: Math.ceil(Math.max(name.implicitWidth, figure.implicitWidth))
    anchors.verticalCenter: parent ? parent.verticalCenter : undefined
    width: most > 0 ? Math.min(most, wide) : wide
    SjText { id: name; width: parent.width; height: 10; verticalAlignment: Text.AlignVCenter; color: root.hot ? SjInk.fg2 : root.faint; font.family: SjInk.mono; font.pixelSize: 8; font.letterSpacing: 0.7; font.capitalization: Font.AllUppercase; text: root.tag }
    SjText { id: figure; width: parent.width; height: 15; verticalAlignment: Text.AlignVCenter; color: root.alarm ? SjInk.amber : root.ink; font.pixelSize: 12; font.weight: Font.DemiBold; font.features: { "tnum": 1 }; text: root.value }
}
