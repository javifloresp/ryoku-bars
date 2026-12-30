import QtQuick

// On or off.
Rectangle {
    id: root
    signal toggled()
    property bool on: false
    property color tone: EnInk.sel
    width: 42
    height: 24
    radius: 12
    color: on ? tone : hover.hovered ? EnInk.lift : EnInk.field
    Behavior on color { ColorAnimation { duration: Prefs.ms(140) } }
    readonly property EnSpring side: EnSpring { grain: 0.01 }
    onOnChanged: { side.send(on ? 1 : 0, 0, 0.26, Prefs.s.bounce ? 0.75 : 1); beat.start(); }
    Component.onCompleted: { side.to = on ? 1 : 0; side.snap(); }
    EnBeat { id: beat; springs: [root.side] }
    Rectangle { x: 4 + 18 * root.side.value; y: 4; width: 16; height: 16; radius: 8; color: root.on ? EnInk.inkOnSel : EnInk.fg2 }
    HoverHandler { id: hover; cursorShape: Qt.PointingHandCursor }
    TapHandler { gesturePolicy: TapHandler.ReleaseWithinBounds; onTapped: root.toggled() }
}
