import QtQuick
import shell.services as Ryoku

// The notices that arrive, one under another on the right. The places are always
// the same eight: each notice takes a free one, and the others make room. Who
// does not fit in the screen waits its turn.
Item {
    id: root
    property string screenName: ""
    // from where the column starts to where it has to end
    property real from: 50
    property real until: 1400
    // the window that is open, which the column steps aside for
    property rect avoid: Qt.rect(0, 0, 0, 0)
    readonly property real gap: 10
    readonly property real wide: 400
    readonly property bool busy: places.some(c => c.nid !== -1)
    readonly property alias moving: beat.running
    // the ones that did not fit
    property int more: 0
    // where each card takes a press, in the coordinates of this item
    property var reach: []
    readonly property var places: Array.from({ length: pool.count }, (_, i) => pool.itemAt(i)).filter(c => c)

    readonly property real corner: width - wide - gap
    readonly property bool met: avoid.width > 0 && avoid.x < corner + wide && avoid.x + avoid.width > corner
    readonly property bool beside: avoid.x - gap - wide >= gap
    readonly property real side: met && beside ? avoid.x - gap - wide : corner
    // in a narrow screen there is no room beside it: they go under it
    readonly property real start: met && !beside ? avoid.y + avoid.height + gap : from
    onStartChanged: arrange()
    EnSpring { id: across }
    EnSpring { id: tail; grain: 0.004 }
    EnSpring { id: foot }
    onSideChanged: {
        if (busy)
            across.send(side, 0, 0.44, 1);
        else {
            across.to = side;
            across.snap();
        }
        arrange();
    }

    function arrange() {
        const ids = Notices.mine ? Array.from(Ryoku.Notifs.popupsOn(root.screenName)).map(n => n.id).filter(id => Notices.said[id] !== undefined) : [];
        for (const c of places)
            if (c.shown && !ids.includes(c.nid))
                c.leave();
        let y = root.start, fresh = 0, out = 0;
        const taken = [];
        for (const id of ids) {
            const said = Notices.said[id];
            let c = places.find(p => p.shown && p.nid === id);
            if (c && c.said !== said)
                c.read(said);
            if (!c && out === 0) {
                // a free one, or the one that is closest to being free
                const left = places.filter(p => !p.shown).sort((a, b) => a.come.value - b.come.value)[0];
                if (left) {
                    left.take(id, said, y, fresh * 0.07);
                    fresh++;
                    c = left;
                }
            }
            if (!c || out > 0 || y + c.need > root.until) {
                out++;
                if (c) {
                    if (c.come.value === 0) { c.leaving = true; c.come.to = 0; c.nid = -1; }
                    else c.leave();
                }
                continue;
            }
            c.move(y);
            taken.push(Qt.rect(root.side, y, root.wide, c.need));
            y += c.need + root.gap;
        }
        root.more = out;
        root.reach = taken;
        if (out > 0) {
            if (tail.value === 0) { foot.to = y; foot.snap(); }
            foot.send(y, 0, 0.42, 1);
        }
        tail.send(out > 0 ? 1 : 0, 0, 0.3, 1);
        beat.start();
    }
    function free() { for (const c of places) if (c.leaving && c.come.value === 0 && c.come.still) { c.leaving = false; c.nid = -1; } }

    Component.onCompleted: { across.to = side; across.snap(); Notices.users += 1; arrange(); }
    Component.onDestruction: Notices.users -= 1
    onUntilChanged: arrange()
    Connections {
        target: Notices
        function onSaidChanged() { Qt.callLater(root.arrange); }
        function onMineChanged() { Qt.callLater(root.arrange); }
    }
    Connections {
        target: Ryoku.Notifs
        function onPopupsChanged() { Qt.callLater(root.arrange); }
    }
    EnBeat {
        id: beat
        springs: [across, tail, foot].concat(...root.places.map(c => c.springs))
        onStepped: root.free()
        onRunningChanged: if (!running) root.free()
    }

    Repeater {
        id: pool
        model: 8
        NoticeCard { objectName: "aviso-" + index; required property int index; x: across.value }
    }
    Rectangle {
        objectName: "aviso-más"
        x: across.value + (root.wide - width) / 2
        y: foot.value
        width: left.implicitWidth + 28
        height: 26
        radius: 13
        color: EnInk.ground
        border { width: 1; color: EnInk.field }
        visible: tail.value > 0.01
        opacity: Math.min(1, tail.value)
        EnTag { id: left; anchors.centerIn: parent; color: EnInk.fg2; text: root.more === 1 ? "Espera 1 más" : "Esperan " + root.more + " más" }
    }
}
