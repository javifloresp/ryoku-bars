import QtQuick
import Quickshell
import shell.services as Ryoku
import Ryoku.Ui.Singletons
import Lithic

// Notices: what needs you first, then the history, newest on top. Click one to
// act on it; the cross wipes it away.
Column {
    id: root
    signal done()
    spacing: 13

    readonly property int count: Ryoku.Notifs.history.length
    readonly property bool needed: Ryoku.Updates.ryokuAvailable

    onVisibleChanged: if (visible) Ryoku.Notifs.markSeen(Date.now())
    onCountChanged: if (visible) Ryoku.Notifs.markSeen(Date.now())

    CutRect {
        visible: root.needed
        width: parent.width
        height: 64
        cut: 8
        fill: Lithic.mineralField("attention")
        Column {
            x: 16
            anchors.verticalCenter: parent.verticalCenter
            spacing: 3
            Tag { ink: Lithic.amber; text: "Te necesita" }
            Label {
                typeRole: "body"
                text: Ryoku.Updates.ryokuPending > 1 ? "Hay " + Ryoku.Updates.ryokuPending + " actualizaciones de Ryoku" : "Hay una actualización de Ryoku"
            }
        }
        Plaque {
            anchors.right: parent.right
            anchors.rightMargin: 13
            anchors.verticalCenter: parent.verticalCenter
            small: true
            text: "Actualizar"
            onClicked: { root.done(); Bus.run("hub open updates"); }
        }
    }

    Heading { title: root.count > 0 ? "Avisos" : "Todo al día"; mark: String(root.count).padStart(2, "0") }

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
            property real wiped: 0
            property real folded: 0
            width: list.width
            height: (words.implicitHeight + 24) * (1 - folded)
            clip: true

            function leave() {
                if (!leaving.running)
                    leaving.start();
            }
            SequentialAnimation {
                id: leaving
                NumberAnimation { target: row; property: "wiped"; to: 1; duration: Prefs.ms(240); easing.type: Easing.BezierSpline; easing.bezierCurve: Lithic.curve }
                NumberAnimation { target: row; property: "folded"; to: 1; duration: Prefs.ms(200); easing.type: Easing.BezierSpline; easing.bezierCurve: Lithic.curve }
                ScriptAction { script: Ryoku.Notifs.dismiss(row.modelData) }
            }

            Item {
                width: parent.width * (1 - row.wiped)
                height: words.implicitHeight + 24
                clip: true
                CutRect {
                    width: row.width
                    height: parent.height
                    cut: 8
                    fill: Lithic.field
                    opacity: rowHover.hovered ? 0.6 : 0
                    Behavior on opacity { NumberAnimation { duration: Prefs.ms(120) } }
                }
                Image {
                    x: 8
                    y: 13
                    width: 24
                    height: 24
                    source: row.modelData.image || (row.modelData.appIcon ? Ryoku.Icons.path(row.modelData.appIcon, false) : "")
                    sourceSize: Qt.size(48, 48)
                    fillMode: Image.PreserveAspectFit
                    asynchronous: true
                    Glyph { anchors.centerIn: parent; visible: parent.status !== Image.Ready; name: "notifications"; size: 18; ink: Lithic.fg3 }
                }
                Column {
                    id: words
                    x: 45
                    y: 12
                    width: row.width - 45 - 44
                    spacing: 3
                    Item {
                        width: parent.width
                        height: 11
                        Tag { width: parent.width - time.width - 8; text: row.modelData.appName || "" }
                        Tag { id: time; anchors.right: parent.right; font.capitalization: Font.MixedCase; text: Ryoku.Notifs.timeLabel(row.modelData) }
                    }
                    Label { width: parent.width; typeRole: "body"; font.weight: Font.DemiBold; text: row.modelData.summary || "" }
                    Label {
                        width: parent.width
                        visible: text !== ""
                        typeRole: "detail"
                        wrapMode: Text.Wrap
                        maximumLineCount: 3
                        text: String(row.modelData.body || "").replace(/<[^>]*>/g, "")
                    }
                }
                HoverHandler { id: rowHover }
                TapHandler {
                    onTapped: {
                        const act = (row.modelData.actions || []).find(a => a.identifier === "default");
                        if (act)
                            act.invoke();
                    }
                }
                IconPlaque {
                    x: row.width - width - 4
                    y: 8
                    small: true
                    kind: "quiet"
                    glyph: "close"
                    accessibleName: "Descartar"
                    onClicked: row.leave()
                }
            }
            Rectangle { visible: row.index > 0; width: parent.width; height: 1; color: Lithic.vein; opacity: 1 - row.wiped }
        }
    }

    Row {
        spacing: 8
        Plaque {
            small: true
            kind: "quiet"
            glyph: Ryoku.Toggles.dnd ? "notifications_off" : "notifications"
            text: Ryoku.Toggles.dnd ? "En silencio" : "No molestar"
            onClicked: Ryoku.Toggles.toggleDnd()
        }
        Plaque { visible: root.count > 0; small: true; kind: "quiet"; glyph: "clear_all"; text: "Descartar todas"; onClicked: Ryoku.Notifs.clearAll() }
    }
}
