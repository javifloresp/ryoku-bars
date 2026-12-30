import QtQuick
import Quickshell
import Lithic

// Tsuba's agents: who waits for you first, then who works, who finished and who
// rests. One that changes travels to its new place. Press it, or Enter, to go
// to its pane.
Item {
    id: root
    property bool live: false
    implicitWidth: 600
    implicitHeight: 550
    readonly property var springs: [first.spring, second.spring, third.spring, board.spring]
    readonly property var loose: [glide].concat(...rowsNow.map(r => [r.put, r.tall, r.out]))
    signal stirred()
    signal done()

    readonly property var agents: TsubaAgents.agents
    // Closed, it does not follow them: a row out of sight that changes what it says
    // still costs a frame. It catches up as it opens, with each one in its place
    // before any of them moves.
    onAgentsChanged: if (live) Qt.callLater(sync)
    property bool awake: false
    onLiveChanged: {
        TsubaAgents.dated = live;
        awake = false;
        if (!live)
            return;
        sync();
        Qt.callLater(() => { root.awake = root.live; });
        glide.to = 0;
        glide.snap();
        view.contentY = 0;
        at = order[0] || "";
    }
    Component.onCompleted: sync()

    // Each agent by its pane, with what is said of it, and the ones there are now
    // from top to bottom. One that left stays in «facts» until it is out of sight.
    property var keys: []
    property var facts: ({})
    property var order: []
    readonly property var rowsNow: Array.from({ length: rows.count }, (_, i) => rows.itemAt(i)).filter(r => r)
    function tell(a) {
        const calls = a.estado === "espera" || a.estado === "error", rank = calls ? 0 : a.estado === "trabaja" ? 1 : a.estado === "listo" ? 2 : 3;
        const plan = a.plan && Number(a.plan.total) > 0 ? { name: String(a.plan.nombre || "Plan"), total: Math.round(Number(a.plan.total)), done: Math.max(0, Math.min(Math.round(Number(a.plan.total)), Math.round(Number(a.plan.hechas)) || 0)) } : null;
        const memory = typeof a.contexto === "number" ? Math.max(0, Math.min(100, Math.round(a.contexto))) : -1;
        return {
            agent: a, gone: false, calls: calls, rank: rank, from: Number(a.desde) || 0, plan: plan, memory: memory,
            name: String(a.nombre || "Sin nombre"), kind: ({ claude: "Claude", codex: "Codex" })[a.agente] || String(a.agente || ""),
            says: String(a.dice || "") || (a.estado === "error" ? "Se detuvo con un error" : ["Espera tu respuesta", "Trabajando", "Terminó", "En calma"][rank]),
            sign: a.estado === "error" ? "error" : ["notifications_active", "bolt", "check", "bedtime"][rank],
            since: a.estado === "error" ? "con error" : ["esperando", "trabajando", "desde que acabó", "en calma"][rank]
        };
    }
    function sync() {
        const facts = ({}), order = [];
        Array.from(root.agents).forEach((a, i) => {
            if (!a)
                return;
            const key = facts["p" + a.pane] ? "p" + a.pane + "#" + i : "p" + a.pane;
            facts[key] = root.tell(a);
            order.push(key);
        });
        // who has waited longest goes first, and who has just finished; those who
        // work keep the order of their tabs
        const nth = order.slice();
        order.sort((x, y) => {
            const a = facts[x], b = facts[y];
            return a.rank - b.rank || (a.rank === 0 ? a.from - b.from : a.rank > 1 ? b.from - a.from : 0) || nth.indexOf(x) - nth.indexOf(y);
        });
        const old = root.keys.filter(k => root.facts[k]);
        old.filter(k => !facts[k]).forEach(k => facts[k] = Object.assign({}, root.facts[k], { gone: true }));
        // the choice stays on its agent, wherever that goes
        const was = root.order.indexOf(root.at);
        root.facts = facts;
        root.order = order;
        if (!order.includes(root.at))
            root.at = order[Math.max(0, Math.min(order.length - 1, was))] || "";
        const fresh = order.filter(k => !old.includes(k));
        if (fresh.length > 0 || old.length !== root.keys.length)
            root.keys = old.concat(fresh);
        root.settle();
    }

    // --- each one to its place ------------------------------------------------

    readonly property real gap: 8
    readonly property bool few: order.length <= 3
    function need(fact) { return root.few || fact.calls ? 118 : 78; }
    // the height the rows ask for
    property real room: 0
    function settle() {
        const place = ({}), over = [];
        let y = 0;
        for (const k of root.order) {
            place[k] = y;
            y += root.need(root.facts[k]) + root.gap;
        }
        const tall = Math.max(0, y - root.gap);
        for (const r of root.rowsNow) {
            const k = r.modelData, fact = root.facts[k];
            if (!fact)
                continue;
            if (fact.gone) {
                if (!root.awake || !r.near || !r.placed)
                    over.push(k);
                else if (r.out.to !== 1)
                    r.out.send(1, 0, 0.2, 1);
                continue;
            }
            const high = root.need(fact);
            if (!root.awake || !r.placed) {
                [[r.put, place[k]], [r.tall, high]].forEach(p => { p[0].to = p[1]; p[0].snap(); });
                r.out.to = 0;
                r.out.snap();
                if (root.awake) {
                    r.out.value = 1;
                    r.out.send(0, 0.06, 0.36, 1);
                }
                r.placed = true;
                continue;
            }
            if (r.out.to !== 0)
                r.out.send(0, 0, 0.36, 1);
            if (r.put.to !== place[k]) {
                r.put.send(place[k], 0, 0.46, Prefs.s.bounce ? 0.84 : 1);
                r.moved = Date.now();
            }
            if (r.tall.to !== high)
                r.tall.send(high, 0, 0.4, 1);
        }
        root.fit(tall);
        if (over.length > 0)
            root.drop(over);
        // nobody sees it, or it has just opened: everything is already in its place
        if (root.awake)
            root.stirred();
    }
    // what is seen goes along with the rows when the list gets too short for it
    function fit(tall) {
        const most = Math.max(0, tall - view.height);
        if (!root.awake && view.contentY > most) {
            glide.to = most;
            glide.snap();
            view.contentY = most;
        } else if ((glide.still ? view.contentY : glide.to) > most) {
            glide.value = view.contentY;
            glide.send(most, 0, 0.4, 1);
        }
        root.room = tall;
    }
    function drop(gone) {
        const facts = Object.assign({}, root.facts);
        gone.forEach(k => delete facts[k]);
        root.keys = root.keys.filter(k => !gone.includes(k));
        root.facts = facts;
    }
    function sweep() {
        const gone = root.rowsNow.filter(r => r.out.value === 1 && r.out.to === 1 && r.fact && r.fact.gone).map(r => r.modelData);
        if (gone.length > 0)
            root.drop(gone);
    }

    // --- choosing one ---------------------------------------------------------

    property string at: ""
    EnSpring { id: glide; onValueChanged: view.contentY = value }
    function reveal() {
        const i = order.indexOf(at);
        if (i < 0)
            return;
        const y = order.slice(0, i).reduce((sum, k) => sum + need(facts[k]) + gap, 0), end = y + need(facts[at]);
        const now = glide.still ? view.contentY : glide.to;
        const to = Math.max(0, Math.min(Math.max(0, room - view.height), y < now ? y : end > now + view.height ? end - view.height : now));
        glide.value = view.contentY;
        glide.send(to, 0, 0.3, 1);
        stirred();
    }
    function go(agent) {
        root.done();
        TsubaAgents.open(agent);
    }
    function key(event) {
        const by = ({ [Qt.Key_Up]: -1, [Qt.Key_Down]: 1, [Qt.Key_PageUp]: -4, [Qt.Key_PageDown]: 4, [Qt.Key_Home]: -order.length, [Qt.Key_End]: order.length })[event.key];
        if (by !== undefined && order.length > 0) {
            at = order[Math.max(0, Math.min(order.length - 1, order.indexOf(at) + by))];
            reveal();
        } else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
            if (!event.isAutoRepeat)
                go(facts[at] ? facts[at].agent : null);
        } else {
            return false;
        }
        return true;
    }

    // --- what is seen ---------------------------------------------------------

    // how many there are of each
    component Sum: Piece {
        id: sum
        property int nth: 0
        property int count: 0
        property string title: ""
        property string sign: ""
        property color ink: EnInk.sel
        x: 16 + nth * (width + 8)
        y: 16
        width: (root.implicitWidth - 32 - 16) / 3
        height: 84
        Rectangle { anchors.fill: parent; radius: 18; color: sum.count > 0 ? Qt.tint(EnInk.card, Qt.alpha(sum.ink, 0.14)) : EnInk.card }
        EnText { objectName: "cuenta"; x: 18; y: 6; font.pixelSize: 40; font.weight: Font.Bold; font.features: { "tnum": 1 }; color: sum.count > 0 ? sum.ink : EnInk.fg3; text: String(sum.count) }
        EnText { x: 18; y: 56; font.pixelSize: 12; color: EnInk.fg2; text: sum.title }
        Glyph { anchors.right: parent.right; anchors.rightMargin: 16; y: 16; name: sum.sign; size: 26; filled: true; ink: sum.count > 0 ? sum.ink : EnInk.lift }
    }
    Sum { id: first; objectName: "te-esperan"; nth: 0; count: TsubaAgents.waiting.length; title: count === 1 ? "Te espera" : "Te esperan"; sign: "notifications_active"; ink: EnInk.amber }
    Sum { id: second; objectName: "trabajan"; nth: 1; count: TsubaAgents.working.length; title: count === 1 ? "Trabaja" : "Trabajan"; sign: "bolt" }
    Sum { id: third; objectName: "terminaron"; nth: 2; count: TsubaAgents.finished.length; title: count === 1 ? "Terminó" : "Terminaron"; sign: "check_circle" }

    Piece {
        id: board
        x: 16
        y: 112
        width: root.implicitWidth - 32
        height: root.implicitHeight - y - 16
        rise: 0
        Column {
            objectName: "vacío"
            anchors.centerIn: parent
            visible: root.keys.length === 0
            spacing: 12
            EnMark { anchors.horizontalCenter: parent.horizontalCenter; width: 72; height: 72; idle: true }
            EnText { anchors.horizontalCenter: parent.horizontalCenter; font.pixelSize: 17; font.weight: Font.Bold; text: TsubaAgents.present ? "No hay agentes" : "Tsuba no se ha abierto" }
            EnText { anchors.horizontalCenter: parent.horizontalCenter; color: EnInk.fg2; text: TsubaAgents.present ? "Tsuba está cerrada, o no hay ninguno en ella" : "Al abrirla, aquí verás a tus agentes" }
            EnPress { objectName: "abrir-tsuba"; anchors.horizontalCenter: parent.horizontalCenter; height: 32; text: "Abrir Tsuba"; onClicked: root.go(null) }
        }
        Flickable {
            id: view
            objectName: "agentes"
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
                    readonly property EnSpring tall: EnSpring {}
                    readonly property EnSpring out: EnSpring { grain: 0.004; onValueChanged: if (value === 1 && to === 1) Qt.callLater(root.sweep) }
                    property bool placed: false
                    readonly property bool near: y + height > view.contentY - 200 && y < view.contentY + view.height + 200
                    // As the page comes, one after another from the top, and the other way
                    // round as it goes
                    readonly property real late: 0.07 * Math.max(0, Math.min(6, Math.floor((put.value - view.contentY) / 86)))
                    readonly property real come: Math.max(0, Math.min(1, (board.at - late) / (1 - late)))
                    // one that has just moved takes no press: you may have been aiming at
                    // the one that was there
                    property double moved: 0
                    objectName: "agente-" + modelData.slice(1)
                    x: 60 * out.value
                    y: put.value + 18 * (1 - come)
                    // who goes up passes over the rest
                    z: put.still ? 0 : put.to < put.value ? 2 : 1
                    width: view.width
                    height: tall.value
                    visible: placed && near && out.value < 1
                    enabled: fact !== null && !fact.gone
                    opacity: come * (1 - Math.max(0, Math.min(1, out.value)))
                    Loader {
                        anchors.fill: parent
                        active: row.near && row.fact !== null
                        sourceComponent: TsubaRow {
                            fact: row.fact
                            chosen: root.at === row.modelData
                            roomy: row.tall.to > 100
                            age: !row.fact ? "" : row.fact.from > 0 ? TsubaAgents.age(row.fact.from) : "–"
                            onPressed: if (Date.now() - row.moved >= 400) root.go(row.fact.agent)
                        }
                    }
                }
            }
        }
    }
}
