import QtQuick
import Quickshell
import shell.services as Ryoku
import Ryoku.Ui.Singletons
import Lithic

// Notices: a pending update first, then the history, newest on top. Click one
// to act on it, or put it away.
Column {
    id: root
    signal done()
    spacing: 12
    readonly property int count: Ryoku.Notifs.history.length
    onVisibleChanged: if (visible) Ryoku.Notifs.markSeen(Date.now())
    onCountChanged: if (visible) Ryoku.Notifs.markSeen(Date.now())

    Item {
        visible: Ryoku.Updates.ryokuAvailable
        width: parent.width
        height: 30
        Glyph { anchors.verticalCenter: parent.verticalCenter; name: "system_update_alt"; size: 19; ink: TsInk.sel }
        TsText { x: 34; anchors.verticalCenter: parent.verticalCenter; text: Ryoku.Updates.ryokuPending > 1 ? "Hay " + Ryoku.Updates.ryokuPending + " actualizaciones de Ryoku" : "Hay una actualización de Ryoku" }
        TsPress { anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter; text: "Actualizar"; onClicked: { root.done(); Bus.run("hub open updates"); } }
    }
    TsHead { title: root.count > 0 ? "Avisos" : "Todo al día"; note: root.count > 0 ? String(root.count) : "" }
    ListView {
        id: list
        width: parent.width
        height: Math.min(contentHeight, 420)
        visible: count > 0
        clip: true
        boundsBehavior: Flickable.StopAtBounds
        // keeps each row across changes, so one leaving does not redraw the rest
        model: ScriptModel { values: Ryoku.Notifs.history }
        delegate: Item {
            id: row
            required property var modelData
            required property int index
            property real folded: 0
            width: list.width
            height: (words.implicitHeight + 22) * (1 - folded)
            opacity: 1 - folded
            clip: true
            SequentialAnimation {
                id: leaving
                NumberAnimation { target: row; property: "folded"; to: 1; duration: Prefs.ms(260); easing.type: Easing.InOutCubic }
                ScriptAction { script: Ryoku.Notifs.dismiss(row.modelData) }
            }
            Rectangle { visible: row.index > 0; width: parent.width; height: 1; color: TsInk.lift }
            Column {
                id: words
                y: 11
                width: parent.width - 70
                spacing: 2
                TsTag { width: parent.width; text: [row.modelData.appName || "", Ryoku.Notifs.timeLabel(row.modelData)].filter(s => s).join(" · ") }
                TsText { width: parent.width; text: row.modelData.summary || "" }
                TsText { width: parent.width; visible: text !== ""; quiet: true; font.pixelSize: 13; wrapMode: Text.Wrap; maximumLineCount: 3; text: String(row.modelData.body || "").replace(/<[^>]*>/g, "") }
                HoverHandler { cursorShape: Qt.PointingHandCursor }
                TapHandler {
                    onTapped: {
                        const act = (row.modelData.actions || []).find(a => a.identifier === "default");
                        if (act)
                            act.invoke();
                    }
                }
            }
            TsPress { objectName: "quitar"; anchors.right: parent.right; y: 12; text: "Quitar"; onClicked: if (!leaving.running) leaving.start() }
        }
    }
    Row {
        spacing: 18
        TsPress { text: Ryoku.Toggles.dnd ? "Volver a avisar" : "No molestar"; onClicked: Ryoku.Toggles.toggleDnd() }
        TsPress { visible: root.count > 0; text: "Quitar todos"; onClicked: Ryoku.Notifs.clearAll() }
    }
}
