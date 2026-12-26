import QtQuick

// A module inside an island.
Item {
    id: root
    signal activated()
    signal secondary()
    signal wheeled(int steps)
    property bool open: false
    property bool alarm: false
    property string value: ""
    property real inset: 8
    // widest the value may get; 0 lets it be
    property real most: 0
    default property alias content: row.data
    width: Math.max(26, row.width + figure.space + inset * 2)
    height: 26

    Rectangle {
        anchors.fill: parent
        radius: 13
        color: TsInk.field
        opacity: root.open || hover.hovered ? 1 : 0
        Behavior on opacity { NumberAnimation { duration: Prefs.ms(130) } }
    }
    Row { id: row; x: (root.width - width - figure.space) / 2; anchors.verticalCenter: parent.verticalCenter; spacing: 6 }
    TsText {
        id: figure
        readonly property real space: text === "" ? 0 : width + 7
        x: row.x + row.width + 7
        anchors.verticalCenter: parent.verticalCenter
        width: root.most > 0 ? Math.min(root.most, Math.ceil(implicitWidth)) : Math.ceil(implicitWidth)
        font.pixelSize: 12
        font.weight: Font.DemiBold
        font.features: { "tnum": 1 }
        text: root.value
        color: root.alarm ? TsInk.amber : root.open || hover.hovered ? TsInk.fg : TsInk.fg2
    }
    HoverHandler { id: hover; cursorShape: Qt.PointingHandCursor }
    TapHandler { gesturePolicy: TapHandler.ReleaseWithinBounds; onTapped: root.activated() }
    TapHandler { gesturePolicy: TapHandler.ReleaseWithinBounds; acceptedButtons: Qt.RightButton; onTapped: root.secondary() }
    WheelHandler {
        acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
        onWheel: event => root.wheeled(event.angleDelta.y > 0 ? 1 : -1)
    }
}
