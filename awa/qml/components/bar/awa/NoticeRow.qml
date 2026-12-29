import QtQuick
import Lithic

// One notice that has just arrived: who says it, what, and what you can answer.
// The line at its foot runs out with its time; who waits for you has none.
Item {
    id: root
    property int nid: -1
    // it is kept by the notice's id, so it stays readable while the island closes
    property var said: Notices.said[nid] || said0
    readonly property var said0: ({ id: -1, app: "", title: "", body: "", waits: false, life: 0, sign: "notifications", since: 0, face: "", buttons: [] })
    readonly property real spent: Notices.spent[nid] || 0
    readonly property color ink: said.waits ? AwInk.amber : AwInk.sel
    implicitWidth: 480
    implicitHeight: Math.max(74, words.y + words.height + 16)

    // one that has just come or moved takes no press: you may have been aiming at
    // the one that was there
    property double moved: Date.now()
    onYChanged: moved = Date.now()
    function press(key) {
        if (Date.now() - root.moved >= 400)
            Notices.answer(root.nid, key);
    }
    property int minutes: 0
    Timer { interval: 60000; repeat: true; running: root.visible && root.said.life === 0; onTriggered: root.minutes = Math.floor((Date.now() - root.said.since) / 60000) }

    TapHandler { enabled: root.said.buttons.length > 1 && !root.said.waits; gesturePolicy: TapHandler.ReleaseWithinBounds; onTapped: root.press("default") }
    Image { id: art; x: 18; y: 16; width: 42; height: 42; source: root.said.face; sourceSize: Qt.size(84, 84); fillMode: Image.PreserveAspectFit; asynchronous: true }
    AwBadge { visible: art.status !== Image.Ready; x: 18; y: 16; width: 42; height: 42; icon: root.said.sign; ink: root.ink }
    Column {
        id: words
        x: 76
        y: 14
        width: parent.width - x - 20
        spacing: 2
        AwTag { width: parent.width; color: root.said.waits ? AwInk.amber : AwInk.fg3; text: root.said.app + (root.said.waits ? " · te espera" + (root.minutes > 0 ? " hace " + root.minutes + " min" : "") : "") }
        AwText { width: parent.width; font.pixelSize: 15; font.weight: Font.DemiBold; wrapMode: Text.Wrap; maximumLineCount: root.said.waits ? 4 : 2; text: root.said.title }
        AwText { width: parent.width; visible: text !== ""; font.pixelSize: 13; color: AwInk.fg2; wrapMode: Text.Wrap; maximumLineCount: root.said.waits ? 4 : 2; text: root.said.body }
        Item { width: 1; height: 5 }
        Flow {
            width: parent.width
            spacing: 6
            Repeater {
                model: root.said.buttons
                Rectangle {
                    id: button
                    required property var modelData
                    required property int index
                    // the first answer is the one that is lit
                    readonly property bool main: index === 0 && root.said.buttons.length > 1
                    objectName: "respuesta-" + root.nid + "-" + modelData.key
                    width: Math.min(words.width, label.implicitWidth + 26)
                    height: 28
                    radius: 14
                    color: main ? (over.hovered ? Qt.lighter(root.ink, 1.12) : root.ink) : over.hovered ? AwInk.lift : AwInk.field
                    AwText { id: label; anchors.centerIn: parent; width: Math.min(implicitWidth, parent.width - 20); font.pixelSize: 12; font.weight: Font.DemiBold; color: button.main ? AwInk.inkOnSel : AwInk.fg; text: button.modelData.text }
                    HoverHandler { id: over; cursorShape: Qt.PointingHandCursor }
                    TapHandler { gesturePolicy: TapHandler.ReleaseWithinBounds; onTapped: root.press(button.modelData.key) }
                }
            }
        }
    }
    Rectangle { visible: root.said.life > 0; x: 18; y: parent.height - 5; width: (parent.width - 36) * (1 - root.spent); height: 3; radius: 1.5; color: Qt.alpha(root.ink, 0.6) }
}
