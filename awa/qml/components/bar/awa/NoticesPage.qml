import QtQuick
import Quickshell
import shell.services as Ryoku
import Ryoku.Ui.Singletons
import Lithic

// Notices: a pending update first, then all that arrived, newest on top. Press
// one to act on it, or put it away.
Item {
    id: root
    signal leave(var then)
    property bool live: false
    property bool calm: false
    readonly property var hints: count > 0 ? [["↑ ↓", "Elegir"], ["Entrar", "Abrir"], ["Supr", "Quitar"]] : [["N", dnd ? "Volver a avisar" : "No molestar"]]
    // the inbox also keeps those whose app already closed
    readonly property var notices: Array.from(Ryoku.Notifs.inbox || Ryoku.Notifs.history || [])
    readonly property int count: notices.length
    readonly property bool dnd: Ryoku.Toggles.dnd
    readonly property bool update: Ryoku.Updates.ryokuAvailable
    readonly property real above: 64 + (update ? 64 : 0)
    property int at: 0
    implicitWidth: 640
    implicitHeight: above + (count > 0 ? count * 84 - 8 : 150)
    onLiveChanged: if (live) { at = 0; list.positionViewAtBeginning(); Ryoku.Notifs.markSeen(Date.now()); }
    onCountChanged: { at = Math.max(0, Math.min(at, count - 1)); if (live) Ryoku.Notifs.markSeen(Date.now()); }

    function act(notice) {
        const act = Array.from(notice.actions || []).find(a => a.identifier === "default");
        if (act)
            root.leave(() => act.invoke());
    }
    function key(event) {
        if (event.key === Qt.Key_N)
            Ryoku.Toggles.toggleDnd();
        else if (root.count === 0)
            return false;
        else if (event.key === Qt.Key_Up || event.key === Qt.Key_Down) {
            root.at = Math.max(0, Math.min(root.count - 1, root.at + (event.key === Qt.Key_Up ? -1 : 1)));
            list.positionViewAtIndex(root.at, ListView.Contain);
        } else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter)
            root.act(root.notices[root.at]);
        else if (event.key === Qt.Key_Delete || event.key === Qt.Key_Backspace)
            Ryoku.Notifs.dismiss(root.notices[root.at]);
        else
            return false;
        return true;
    }

    AwCard {
        width: parent.width
        height: 52
        Glyph { x: 18; anchors.verticalCenter: parent.verticalCenter; name: root.dnd ? "notifications_off" : "notifications"; size: 22; filled: true; ink: root.dnd ? AwInk.fg3 : AwInk.sel }
        AwText { x: 50; anchors.verticalCenter: parent.verticalCenter; font.pixelSize: 16; font.weight: Font.DemiBold; text: root.count === 0 ? "Todo al día" : root.count === 1 ? "1 aviso" : root.count + " avisos" }
        Row {
            anchors.right: parent.right
            anchors.rightMargin: 12
            anchors.verticalCenter: parent.verticalCenter
            spacing: 8
            AwPress { objectName: "silencio"; height: 30; text: root.dnd ? "Volver a avisar" : "No molestar"; onClicked: Ryoku.Toggles.toggleDnd() }
            AwPress { objectName: "quitar-todos"; visible: root.count > 0; height: 30; text: "Quitar todos"; onClicked: Ryoku.Notifs.clearAll() }
        }
    }
    Rectangle {
        visible: root.update
        y: 64
        width: parent.width
        height: 52
        radius: 16
        color: AwInk.tint
        Glyph { x: 18; anchors.verticalCenter: parent.verticalCenter; name: "system_update_alt"; size: 22; ink: AwInk.sel }
        AwText { x: 50; anchors.verticalCenter: parent.verticalCenter; font.weight: Font.DemiBold; text: Ryoku.Updates.ryokuPending > 1 ? "Hay " + Ryoku.Updates.ryokuPending + " actualizaciones de Ryoku" : "Hay una actualización de Ryoku" }
        AwPress { anchors.right: parent.right; anchors.rightMargin: 12; anchors.verticalCenter: parent.verticalCenter; height: 30; text: "Ver"; onClicked: root.leave(() => Bus.run("hub open updates")) }
    }
    AwCard {
        visible: root.count === 0
        y: root.above
        width: parent.width
        height: 150
        Column {
            anchors.centerIn: parent
            spacing: 8
            Glyph { anchors.horizontalCenter: parent.horizontalCenter; name: "done_all"; size: 44; ink: AwInk.sel }
            AwText { anchors.horizontalCenter: parent.horizontalCenter; color: AwInk.fg2; text: root.dnd ? "No molestar está encendido: los avisos llegan aquí sin sonar" : "Cuando llegue un aviso se queda aquí" }
        }
    }
    ListView {
        id: list
        objectName: "avisos"
        visible: root.count > 0
        y: root.above
        width: parent.width
        height: root.height - y
        clip: true
        spacing: 8
        interactive: contentHeight > height + 1
        boundsBehavior: Flickable.StopAtBounds
        // keeps each row across changes, so one leaving does not make the rest again
        model: ScriptModel { values: root.notices }
        remove: Transition { NumberAnimation { property: "opacity"; to: 0; duration: Prefs.ms(140) } }
        displaced: Transition { NumberAnimation { properties: "y"; duration: Prefs.ms(280); easing.type: Easing.OutCubic } NumberAnimation { property: "opacity"; to: 1; duration: Prefs.ms(140) } }
        delegate: AwCard {
            id: row
            required property var modelData
            required property int index
            readonly property string face: Ryoku.Notifs.imageUrl(modelData.image, false) || Ryoku.Notifs.imageUrl(modelData.appIcon, true) || String(Ryoku.Icons.appIcon(modelData.desktopEntry || modelData.appName || "") || "")
            readonly property var acts: Array.from(modelData.actions || []).filter(a => a.identifier !== "default" && a.text).slice(0, 2)
            width: 640
            height: 76
            color: over.hovered || root.at === index ? AwInk.field : AwInk.card
            Behavior on color { ColorAnimation { duration: Prefs.ms(130) } }
            HoverHandler { id: over }
            TapHandler { gesturePolicy: TapHandler.ReleaseWithinBounds; onTapped: root.act(row.modelData) }
            Image { id: art; x: 16; anchors.verticalCenter: parent.verticalCenter; width: 40; height: 40; source: row.face; sourceSize: Qt.size(80, 80); fillMode: Image.PreserveAspectFit; asynchronous: true }
            AwBadge { visible: art.status !== Image.Ready; x: 16; anchors.verticalCenter: parent.verticalCenter; icon: "notifications" }
            Column {
                x: 72
                width: parent.width - 72 - tools.width - 24
                anchors.verticalCenter: parent.verticalCenter
                spacing: 1
                AwTag { width: parent.width; text: [row.modelData.appName || "", Ryoku.Notifs.timeLabel(row.modelData)].filter(s => s).join(" · ") }
                AwText { width: parent.width; font.pixelSize: 14; font.weight: Font.DemiBold; text: row.modelData.summary || "" }
                AwText { width: parent.width; visible: text !== ""; font.pixelSize: 12; color: AwInk.fg2; text: String(row.modelData.body || "").replace(/<[^>]*>/g, "").replace(/\s+/g, " ") }
            }
            Row {
                id: tools
                anchors.right: parent.right
                anchors.rightMargin: 12
                anchors.verticalCenter: parent.verticalCenter
                spacing: 6
                Repeater {
                    model: row.acts
                    AwPress { required property var modelData; height: 30; text: String(modelData.text); onClicked: modelData.invoke() }
                }
                AwRound { objectName: "quitar"; width: 32; height: 30; icon: "close"; onClicked: Ryoku.Notifs.dismiss(row.modelData) }
            }
        }
    }
}
