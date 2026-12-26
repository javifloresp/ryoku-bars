import QtQuick
import Lithic

// A sign you can press inside a pane, with a number beside it if it has one.
Item {
    id: root
    signal activated()
    signal secondary()
    property string icon: ""
    property string value: ""
    property bool open: false
    property bool lit: false
    property bool faint: false
    property bool alarm: false
    width: value === "" ? 26 : 34 + figure.implicitWidth
    height: 24
    Rectangle { anchors.fill: parent; radius: 7; color: SjInk.lift; opacity: root.open || hover.hovered ? 1 : 0; Behavior on opacity { NumberAnimation { duration: Prefs.ms(130) } } }
    Glyph { x: 5; anchors.verticalCenter: parent.verticalCenter; name: root.icon; size: 16; ink: root.alarm ? SjInk.amber : root.lit ? SjInk.sel : root.faint ? SjInk.fg3 : SjInk.fg2 }
    SjText { id: figure; x: 26; anchors.verticalCenter: parent.verticalCenter; font.pixelSize: 12; font.weight: Font.DemiBold; text: root.value }
    HoverHandler { id: hover; cursorShape: Qt.PointingHandCursor }
    TapHandler { gesturePolicy: TapHandler.ReleaseWithinBounds; onTapped: root.activated() }
    TapHandler { gesturePolicy: TapHandler.ReleaseWithinBounds; acceptedButtons: Qt.RightButton; onTapped: root.secondary() }
}
