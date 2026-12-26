import QtQuick

// A module: its kanji, a hairline, its name and its value.
Item {
    id: root
    signal activated()
    signal secondary()
    signal wheeled(int steps)
    property string kanji: ""
    property string tag: ""
    property string value: ""
    property bool open: false
    property bool alarm: false
    // widest the value may get; 0 lets it be
    property real most: 0
    width: words.x + words.width
    height: 32

    EmKanji {
        id: sign
        anchors.verticalCenter: parent.verticalCenter
        font.pixelSize: 18
        text: root.kanji
        color: root.alarm ? EmInk.alarm : EmInk.ink
        opacity: root.open || hover.hovered ? 1 : 0.66
        Behavior on opacity { NumberAnimation { duration: Prefs.ms(130) } }
    }
    Rectangle { x: sign.width + 6; anchors.verticalCenter: parent.verticalCenter; width: 1; height: 20; color: EmInk.line; opacity: 0.7 }
    Column {
        id: words
        readonly property real wide: Math.ceil(Math.max(name.implicitWidth, figure.implicitWidth))
        x: sign.width + 13
        anchors.verticalCenter: parent.verticalCenter
        width: root.most > 0 ? Math.min(root.most, wide) : wide
        EmTag { id: name; width: parent.width; height: 11; verticalAlignment: Text.AlignVCenter; font.pixelSize: 8; font.letterSpacing: 1.1; text: root.tag; quiet: !root.open && !hover.hovered }
        EmText { id: figure; width: parent.width; height: 16; verticalAlignment: Text.AlignVCenter; font.pixelSize: 12; text: root.value; color: root.alarm ? EmInk.alarm : EmInk.ink; opacity: root.open || root.alarm || hover.hovered ? 1 : 0.84 }
    }
    HoverHandler { id: hover; cursorShape: Qt.PointingHandCursor }
    TapHandler { gesturePolicy: TapHandler.ReleaseWithinBounds; onTapped: root.activated() }
    TapHandler { gesturePolicy: TapHandler.ReleaseWithinBounds; acceptedButtons: Qt.RightButton; onTapped: root.secondary() }
    WheelHandler {
        acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
        onWheel: event => root.wheeled(event.angleDelta.y > 0 ? 1 : -1)
    }
}
