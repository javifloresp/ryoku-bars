import QtQuick
import Lithic

// One result of the launcher. It is lent to one after another.
Item {
    id: root
    signal chosen()
    property string key: ""
    property var row: null
    // its place in the list
    property int nth: 0
    readonly property EnSpring place: EnSpring {}
    readonly property EnSpring show: EnSpring { grain: 0.004 }
    // under the light
    property bool lit: false
    property var entry: null
    property string kind: ""
    property string sign: "apps"
    height: 46
    visible: row !== null && show.value > 0.004
    opacity: Math.max(0, Math.min(1, show.value))
    // it rises as it comes, and goes where it is
    transform: Translate { y: root.show.to === 1 ? 14 * (1 - root.show.value) : 0 }
    readonly property color ink: lit ? EnInk.inkOnSel : EnInk.fg

    Rectangle { visible: over.hovered && !root.lit; anchors.fill: parent; radius: 12; color: EnInk.field }
    Image { id: icon; x: 12; y: 9; width: 28; height: 28; source: root.row ? String(root.row.icon || "") : ""; sourceSize: Qt.size(56, 56); fillMode: Image.PreserveAspectFit; asynchronous: true }
    Glyph { anchors.centerIn: icon; visible: icon.status === Image.Null || icon.status === Image.Error; size: 22; ink: root.lit ? EnInk.inkOnSel : EnInk.fg2; name: root.sign }
    Column {
        x: 54
        width: side.x - x - 12
        anchors.verticalCenter: parent.verticalCenter
        EnText { width: parent.width; font.pixelSize: 14; font.weight: Font.DemiBold; color: root.ink; text: root.row ? root.row.title || "" : "" }
        EnTag { width: parent.width; visible: text !== ""; color: root.lit ? EnInk.inkOnSel : EnInk.fg3; text: root.row ? root.row.note || root.row.subtitle || (root.entry ? root.entry.comment || root.entry.genericName || "" : "") : "" }
    }
    EnTag { id: side; anchors.right: parent.right; anchors.rightMargin: 14; anchors.verticalCenter: parent.verticalCenter; color: root.lit ? EnInk.inkOnSel : EnInk.fg3; text: root.kind }
    HoverHandler { id: over; cursorShape: Qt.PointingHandCursor }
    TapHandler { gesturePolicy: TapHandler.ReleaseWithinBounds; onTapped: if (root.show.to === 1) root.chosen() }
}
