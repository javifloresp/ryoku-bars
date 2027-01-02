import QtQuick

// A heading with the switch of what it names.
Item {
    id: root
    signal toggled()
    property string title: ""
    property bool on: false
    property bool switchable: true
    width: parent ? parent.width : 0
    height: 28
    WkText { anchors.verticalCenter: parent.verticalCenter; font.pixelSize: 16; font.weight: Font.DemiBold; text: root.title }
    Rectangle {
        visible: root.switchable
        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
        width: 42
        height: 24
        radius: 12
        color: root.on ? WkInk.sel : WkInk.lift
        Behavior on color { ColorAnimation { duration: Prefs.ms(160) } }
        Rectangle {
            y: 4
            x: root.on ? 22 : 4
            width: 16
            height: 16
            radius: 8
            color: root.on ? WkInk.inkOnSel : WkInk.fg2
            Behavior on x { NumberAnimation { duration: Prefs.ms(180); easing.type: Easing.OutCubic } }
        }
        HoverHandler { cursorShape: Qt.PointingHandCursor }
        TapHandler { gesturePolicy: TapHandler.ReleaseWithinBounds; onTapped: root.toggled() }
    }
}
