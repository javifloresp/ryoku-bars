import QtQuick
import Quickshell
import shell.services as Ryoku
import Lithic

// All that arrived, newest on top, also what its app already took back. A row
// goes out before the rest close over it, whoever took it away.
Item {
    id: root
    property bool live: false
    implicitWidth: 470
    implicitHeight: 540
    readonly property var pieces: [head, board, quiet]
    readonly property var springs: pieces.map(p => p.spring)
    readonly property var loose: [glide].concat(...rowsNow.map(r => [r.put, r.out]))
    signal stirred()
    signal done()

    readonly property var notices: Array.from(Ryoku.Notifs.inbox || Ryoku.Notifs.history || [])
    readonly property int count: notices.length
    readonly property bool dnd: Ryoku.Toggles.dnd === true
    onLiveChanged: if (live) { at = 0; glide.to = 0; glide.snap(); view.contentY = 0; Ryoku.Notifs.markSeen(Date.now()); }
    onNoticesChanged: { Qt.callLater(sync); if (live) Ryoku.Notifs.markSeen(Date.now()); }
    Component.onCompleted: sync()

    // The rows by a key of their own, in order, with what they say. The service
    // changes a notice for a copy when its app takes it back: it is the same row.
    property var keys: []
    property var facts: ({})
    property int last: 0
    readonly property var rowsNow: Array.from({ length: rows.count }, (_, i) => rows.itemAt(i)).filter(r => r)
    function sync() {
        const old = root.keys, next = [], facts = ({}), used = ({}), now = root.notices;
        const same = (f, n) => f.app === String(n.appName || "") && f.title === Notices.plain(n.summary) && f.body === Notices.plain(n.body);
        const ids = now.map(n => n.id);
        for (const n of now) {
            let key = old.find(k => !used[k] && !root.facts[k].gone && root.facts[k].id === n.id)
                || old.find(k => !used[k] && !root.facts[k].gone && !ids.includes(root.facts[k].id) && same(root.facts[k], n));
            if (!key)
                key = "r" + ++root.last;
            used[key] = true;
            next.push(key);
            facts[key] = { id: n.id, notice: n, gone: false, app: String(n.appName || ""), title: Notices.plain(n.summary), body: Notices.plain(n.body), time: Ryoku.Notifs.timeLabel(n), face: Notices.face(n), sign: Notices.sign(n), waits: Notices.waits(n),
                acts: Array.from(n.actions || []).filter(a => a.identifier !== "default" && a.text).slice(0, 2).map(a => ({ key: a.identifier, text: String(a.text) })) };
        }
        // who is no longer there goes out from where it was
        old.forEach((k, i) => {
            if (used[k])
                return;
            const before = old.slice(0, i).reverse().find(b => next.includes(b));
            next.splice(before ? next.indexOf(before) + 1 : 0, 0, k);
            facts[k] = Object.assign({}, root.facts[k], { gone: true, notice: null });
        });
        root.facts = facts;
        if (next.join() !== old.join())
            root.keys = next;
        root.at = Math.max(0, Math.min(root.at, root.count - 1));
        root.settle();
    }
    // each row to its place; with nobody looking, at once
    readonly property real step: 82
    // the height the rows ask for. It changes here and not with the count, so the
    // list never closes before its rows do
    property real room: 0
    function settle() {
        let y = 0, late = 0;
        const over = [];
        for (const k of root.keys) {
            const r = root.rowsNow.find(r => r.modelData === k);
            if (!r)
                continue;
            const gone = root.facts[k].gone;
            if (!root.live) {
                r.put.to = y; r.put.snap(); r.placed = true;
                r.out.to = 0; r.out.snap();
                if (gone)
                    over.push(k);
            } else if (gone) {
                if (!r.near)
                    over.push(k);
                else if (r.out.to !== 1)
                    r.out.send(1, Math.min(8, late++) * 0.025, 0.2, 1);
            } else if (!r.placed) {
                r.put.to = y; r.put.snap(); r.placed = true;
                r.out.value = 1;
                r.out.send(0, 0.04, 0.36, 1);
            } else if (r.put.to !== y)
                r.put.send(y, 0, 0.4, Prefs.s.bounce ? 0.86 : 1);
            if (!gone)
                y += root.step;
        }
        root.fit();
        if (over.length > 0)
            root.drop(over);
        // closed, everything is already in its place
        if (root.live)
            root.stirred();
    }
    // what is seen goes along with the rows when the list gets too short for it
    function fit() {
        // the last ones go out from where they are seen
        if (root.live && root.count === 0 && root.keys.length > 0)
            return;
        const tall = Math.max(0, root.count * root.step - 6), most = Math.max(0, tall - view.height);
        if (!root.live && view.contentY > most) {
            glide.to = most;
            glide.snap();
            view.contentY = most;
        } else if ((glide.still ? view.contentY : glide.to) > most) {
            glide.value = view.contentY;
            glide.send(most, 0, 0.4, Prefs.s.bounce ? 0.86 : 1);
        }
        root.room = tall;
    }
    function drop(gone) {
        const facts = Object.assign({}, root.facts);
        gone.forEach(k => delete facts[k]);
        root.keys = root.keys.filter(k => !gone.includes(k));
        root.facts = facts;
        if (root.keys.length === 0) {
            glide.to = 0;
            glide.snap();
            view.contentY = 0;
            root.room = 0;
        }
    }
    // the ones that are already out go all at once
    function sweep() {
        const gone = root.rowsNow.filter(r => r.out.value === 1 && r.out.to === 1 && r.fact && r.fact.gone).map(r => r.modelData);
        if (gone.length > 0)
            root.drop(gone);
    }

    // by keyboard: which of the ones that stay
    property int at: 0
    readonly property var staying: keys.filter(k => facts[k] && !facts[k].gone)
    EnSpring { id: glide; onValueChanged: view.contentY = value }
    function reveal() {
        const y = at * step, most = Math.max(0, room - view.height);
        const to = Math.max(0, Math.min(most, y < view.contentY ? y : y + step > view.contentY + view.height ? y + step - view.height : view.contentY));
        glide.value = view.contentY;
        glide.send(to, 0, 0.3, 1);
        stirred();
    }
    function open(key) {
        const n = facts[key] ? facts[key].notice : null, act = n ? Array.from(n.actions || []).find(a => a.identifier === "default") : null;
        if (!act)
            return;
        root.done();
        act.invoke();
    }
    function put(key) { if (facts[key] && facts[key].notice) Ryoku.Notifs.dismiss(facts[key].notice); }
    function key(event) {
        if (event.key === Qt.Key_N)
            Ryoku.Toggles.toggleDnd();
        else if (root.count === 0)
            return false;
        else if (event.key === Qt.Key_Up || event.key === Qt.Key_Down) {
            root.at = Math.max(0, Math.min(root.count - 1, root.at + (event.key === Qt.Key_Up ? -1 : 1)));
            root.reveal();
        } else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter)
            root.open(root.staying[root.at]);
        else if (event.key === Qt.Key_Delete || event.key === Qt.Key_Backspace)
            root.put(root.staying[root.at]);
        else
            return false;
        return true;
    }

    Piece {
        id: head
        x: 24
        y: 20
        width: root.implicitWidth - 48
        height: 32
        EnText { anchors.verticalCenter: parent.verticalCenter; font.pixelSize: 17; font.weight: Font.Bold; text: root.count === 0 ? "Todo al día" : root.count === 1 ? "1 aviso" : root.count + " avisos" }
        EnPress { objectName: "quitar-todos"; visible: root.count > 0; anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter; height: 30; text: "Quitar todos"; onClicked: Ryoku.Notifs.clearAll() }
    }
    Piece {
        id: board
        x: 16
        y: 64
        width: root.implicitWidth - 32
        height: root.implicitHeight - y - 72
        Column {
            anchors.centerIn: parent
            visible: root.keys.length === 0
            spacing: 10
            Glyph { anchors.horizontalCenter: parent.horizontalCenter; name: "done_all"; size: 46; ink: EnInk.sel }
            EnText { anchors.horizontalCenter: parent.horizontalCenter; color: EnInk.fg2; text: root.dnd ? "Los avisos llegan aquí sin aparecer" : "Cuando llegue un aviso se queda aquí" }
        }
        Flickable {
            id: view
            objectName: "historial"
            anchors.fill: parent
            clip: true
            contentHeight: Math.max(root.room, glide.still ? 0 : glide.value + height)
            interactive: contentHeight > height + 1
            boundsBehavior: Flickable.StopAtBounds
            Repeater {
                id: rows
                model: ScriptModel { values: root.keys }
                onItemAdded: Qt.callLater(root.settle)
                Item {
                    id: row
                    required property string modelData
                    readonly property var fact: root.facts[modelData] || null
                    readonly property EnSpring put: EnSpring {}
                    readonly property EnSpring out: EnSpring { grain: 0.004; onValueChanged: if (value === 1 && to === 1) Qt.callLater(root.sweep) }
                    property bool placed: false
                    readonly property bool near: y + height > view.contentY - 200 && y < view.contentY + view.height + 200
                    readonly property bool chosen: root.staying[root.at] === modelData
                    objectName: "fila-" + (fact ? fact.id : "")
                    x: 60 * out.value
                    y: put.value
                    width: view.width
                    height: 76
                    visible: placed && near && out.value < 1
                    enabled: fact !== null && !fact.gone
                    opacity: 1 - Math.max(0, Math.min(1, out.value))
                    // a hundred of them can wait here: only those in sight are made
                    Loader {
                        anchors.fill: parent
                        active: row.near && row.fact !== null
                        sourceComponent: Rectangle {
                            radius: 18
                            color: over.hovered || row.chosen ? EnInk.field : EnInk.card
                            HoverHandler { id: over }
                            TapHandler { gesturePolicy: TapHandler.ReleaseWithinBounds; onTapped: root.open(row.modelData) }
                            NoticeFace { x: 14; anchors.verticalCenter: parent.verticalCenter; width: 40; height: 40; face: row.fact ? row.fact.face : ""; icon: row.fact ? row.fact.sign : ""; ink: row.fact && row.fact.waits ? EnInk.amber : EnInk.sel }
                            Column {
                                x: 66
                                width: parent.width - x - tools.width - 22
                                anchors.verticalCenter: parent.verticalCenter
                                spacing: 1
                                EnTag { width: parent.width; text: row.fact ? [row.fact.app, row.fact.time].filter(s => s).join(" · ") : "" }
                                EnText { width: parent.width; font.weight: Font.DemiBold; maximumLineCount: 1; text: row.fact ? row.fact.title.replace(/\s+/g, " ") : "" }
                                EnText { width: parent.width; visible: text !== ""; font.pixelSize: 12; color: EnInk.fg2; text: row.fact ? row.fact.body.replace(/\s+/g, " ") : "" }
                            }
                            Row {
                                id: tools
                                anchors.right: parent.right
                                anchors.rightMargin: 12
                                anchors.verticalCenter: parent.verticalCenter
                                spacing: 6
                                Repeater {
                                    model: row.fact ? row.fact.acts : []
                                    EnPress {
                                        required property var modelData
                                        height: 30
                                        text: modelData.text.length > 14 ? modelData.text.slice(0, 13) + "…" : modelData.text
                                        onClicked: { const n = row.fact ? row.fact.notice : null, act = n ? Array.from(n.actions || []).find(a => a.identifier === modelData.key) : null; if (act) act.invoke(); }
                                    }
                                }
                                EnRound { objectName: "quitar"; width: 30; height: 30; radius: 11; icon: "close"; onClicked: root.put(row.modelData) }
                            }
                        }
                    }
                }
            }
        }
    }
    Piece {
        id: quiet
        x: 16
        y: root.implicitHeight - 60
        width: root.implicitWidth - 32
        height: 44
        Rectangle { anchors.fill: parent; radius: 16; color: EnInk.card }
        Glyph { x: 14; anchors.verticalCenter: parent.verticalCenter; name: root.dnd ? "notifications_off" : "notifications"; size: 19; filled: true; ink: root.dnd ? EnInk.fg3 : EnInk.sel }
        EnText { x: 44; anchors.verticalCenter: parent.verticalCenter; text: "No molestar" }
        EnSwitch { objectName: "no-molestar"; anchors.right: parent.right; anchors.rightMargin: 12; anchors.verticalCenter: parent.verticalCenter; on: root.dnd; onToggled: Ryoku.Toggles.toggleDnd() }
    }
}
