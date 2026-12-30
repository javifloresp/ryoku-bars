import QtQuick
import Lithic

// Claude: the limits of the plan and when they start again, what it would cost at
// API prices, day by day, and the part of each model. It keeps its size whatever
// is missing.
Item {
    id: root
    property bool live: false
    implicitWidth: 780
    implicitHeight: 584
    readonly property var pieces: [head, bare].concat(all(plan), all(sums), [daily, parts])
    readonly property var springs: pieces.map(p => p.spring)
    signal stirred()
    function all(from) { return Array.from({ length: from.count }, (_, i) => from.itemAt(i)).filter(p => p); }
    function lead(late) {
        pieces.forEach((p, i) => p.spring.send(1, late + i * 0.035, 0.46, Prefs.s.bounce ? 0.8 : 1));
        all(plan).forEach((p, i) => p.dial.lead(late + 0.1 + i * 0.05));
        grow.to = 0;
        grow.snap();
        grow.send(1, late + 0.22, 0.9, 1);
    }
    // how far the days have grown
    readonly property var loose: [grow]
    EnSpring { id: grow; grain: 0.002 }
    // once nothing moves: starting a program costs a frame
    readonly property bool calm: live && springs.every(s => s.still)
    property bool reading: false
    function read(on) {
        if (on === reading)
            return;
        reading = on;
        ClaudeUsage.users += on ? 1 : -1;
        if (on)
            ClaudeUsage.refresh();
    }
    Timer { running: root.calm && !root.reading; interval: 120; onTriggered: root.read(true) }
    onLiveChanged: {
        if (live)
            return;
        read(false);
        // the days stay as far as they got, or the clock would go on for them
        grow.to = grow.value;
        grow.snap();
        grow.wait = 0;
    }
    Component.onDestruction: read(false)
    function key(event) {
        if (event.key !== Qt.Key_R)
            return false;
        ClaudeUsage.refresh();
        return true;
    }

    readonly property var usage: ClaudeUsage.data
    readonly property string problem: ClaudeUsage.error || (usage && usage.plan && usage.plan.error ? String(usage.plan.error) : "")
    readonly property var limits: Array.from(ClaudeUsage.limits).slice(0, 3)
    readonly property bool counted: !!ClaudeUsage.totals
    // with only one of the two, it takes all the room
    readonly property real planTall: counted ? 156 : implicitHeight - 72 - 24

    function money(v) {
        v = Number(v) || 0;
        return "$" + (v >= 100 ? Math.round(v).toLocaleString(Qt.locale("es_MX"), "f", 0) : v.toFixed(2));
    }
    function tokens(v) {
        v = Number(v) || 0;
        return v >= 1e6 ? Math.round(v / 1e6).toLocaleString(Qt.locale("es_MX"), "f", 0) + " M" : v >= 1e3 ? Math.round(v / 1e3) + " k" : String(v);
    }
    property real now: Date.now()
    Timer { interval: 30000; repeat: true; triggeredOnStart: true; running: root.live; onTriggered: root.now = Date.now() }
    function span(ms) {
        if (!isFinite(ms) || ms <= 0)
            return "";
        const h = Math.floor(ms / 3600000), m = Math.floor(ms % 3600000 / 60000);
        return h >= 24 ? Math.floor(h / 24) + " d " + h % 24 + " h" : h > 0 ? h + " h " + m + " min" : Math.max(1, m) + " min";
    }
    function resetIn(iso) { return iso ? span(new Date(iso).getTime() - now) : ""; }
    readonly property string age: {
        const ms = usage && usage.ahora ? now - new Date(usage.ahora).getTime() : NaN;
        return !isFinite(ms) ? "" : ms < 60000 ? "Al momento" : "Hace " + span(ms);
    }

    component Line: EnText { width: parent.width; font.features: { "tnum": 1 } }
    component Card: Piece {
        Rectangle { z: -1; anchors.fill: parent; radius: 20; color: EnInk.card }
    }

    Piece {
        id: head
        x: 24
        y: 20
        width: parent.width - 48
        height: 40
        EnText { id: named; x: 4; anchors.verticalCenter: parent.verticalCenter; font.pixelSize: 17; font.weight: Font.Bold; text: "Claude" }
        EnText { anchors.left: named.right; anchors.leftMargin: 10; anchors.right: aged.left; anchors.rightMargin: 10; anchors.baseline: named.baseline; color: root.problem !== "" ? EnInk.amber : EnInk.fg3; text: root.problem || ClaudeUsage.plan }
        EnTag { id: aged; anchors.right: again.left; anchors.rightMargin: 12; anchors.verticalCenter: parent.verticalCenter; text: root.age }
        EnRound { id: again; objectName: "claude-actualizar"; anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter; width: 36; height: 36; icon: "refresh"; onClicked: ClaudeUsage.refresh() }
    }

    // nothing of the plan
    Item {
        visible: root.limits.length === 0
        Card {
            id: bare
            x: 24
            y: 72
            width: 732
            height: root.planTall
            Column {
                anchors.centerIn: parent
                spacing: root.counted ? 12 : 16
                Rectangle { anchors.horizontalCenter: parent.horizontalCenter; width: root.counted ? 72 : 128; height: width; radius: width / 2; color: EnInk.sel; Glyph { anchors.centerIn: parent; name: "neurology"; size: parent.width * 0.53; filled: true; ink: EnInk.inkOnSel } }
                EnText { anchors.horizontalCenter: parent.horizontalCenter; font.pixelSize: root.counted ? 15 : 19; font.weight: Font.DemiBold; text: root.usage ? "El plan no dio sus límites" : "Todavía no hay datos del consumo" }
                EnTag { visible: !root.counted; anchors.horizontalCenter: parent.horizontalCenter; text: root.usage ? "Los días y los modelos aparecen cuando usas Claude Code en esta máquina" : "Se leen con el plugin «Consumo de Claude»" }
            }
        }
    }
    Repeater {
        id: plan
        model: 3
        Card {
            id: limit
            required property int index
            readonly property var of: root.limits[index] || null
            readonly property real pct: of ? Number(of.pct) || 0 : 0
            readonly property alias dial: dial
            readonly property int among: Math.max(1, root.limits.length)
            // tall, the disc is over the words
            readonly property bool tall: !root.counted
            readonly property real wide: (732 - 12 * (among - 1)) / among
            x: 24 + index * (wide + 12)
            y: 72
            width: of ? wide : 0
            height: root.planTall
            // nothing of a limit that is not there
            Item {
                visible: limit.of !== null
                width: limit.wide
                height: parent.height
                EnText { x: 18; y: 14; width: parent.width - 36; horizontalAlignment: words.side; font.pixelSize: 15; font.weight: Font.DemiBold; text: limit.of ? limit.of.nombre : "" }
                EnDial { id: dial; width: limit.tall ? 220 : 100; band: limit.tall ? 14 : 8; x: limit.tall ? (parent.width - width) / 2 : 18; y: limit.tall ? 84 : 42; part: limit.pct / 100; alarm: limit.pct >= ClaudeUsage.warn }
                // one figure beside the other if there is room, or one over the other
                Item {
                    id: words
                    readonly property int side: limit.tall ? Text.AlignHCenter : Text.AlignLeft
                    readonly property bool wide: !limit.tall && limit.among < 3
                    x: limit.tall ? 18 : wide ? 140 : 132
                    y: limit.tall ? 340 : wide ? 56 : 49
                    width: parent.width - x - (wide ? 24 : 8)
                    Column {
                        width: words.wide ? parent.width * 0.6 : parent.width
                        Line { horizontalAlignment: words.side; quiet: true; font.pixelSize: 11; text: when.text !== "" ? "Se reinicia en" : "Sin fecha de reinicio" }
                        Line { id: when; visible: text !== ""; horizontalAlignment: words.side; font.pixelSize: words.wide || limit.tall ? 20 : 16; font.weight: Font.Bold; text: limit.of ? root.resetIn(limit.of.reinicio) : "" }
                    }
                    Column {
                        x: words.wide ? parent.width * 0.64 : 0
                        y: words.wide ? 0 : limit.tall ? 54 : 46
                        width: parent.width - x
                        Line { horizontalAlignment: words.side; quiet: true; font.pixelSize: 11; text: "Queda" }
                        Line { horizontalAlignment: words.side; font.pixelSize: words.wide || limit.tall ? 20 : 16; font.weight: Font.Bold; color: dial.alarm ? EnInk.amber : EnInk.fg; text: Math.max(0, 100 - Math.round(limit.pct)) + " %" }
                    }
                    EnLine { visible: words.wide; y: 58; width: parent.width; part: limit.pct / 100; alarm: dial.alarm }
                }
            }
        }
    }

    Item {
        visible: root.counted
        Repeater {
            id: sums
            model: [["hoy", "Hoy, a precio de API", "today"], ["semana", "Semana, a precio de API", "date_range"], ["mes", "Mes, a precio de API", "calendar_month"]]
            Card {
                id: total
                required property var modelData
                required property int index
                readonly property var sum: ClaudeUsage.totals ? ClaudeUsage.totals[modelData[0]] : null
                x: 24 + index * 248
                y: 240
                width: 236
                height: 92
                Glyph { x: 18; y: 12; name: total.modelData[2]; size: 17; filled: true; ink: EnInk.sel }
                EnText { x: 42; y: 13; font.pixelSize: 12; color: EnInk.fg2; text: total.modelData[1] }
                EnText { x: 18; y: text.length > 6 ? 40 : 36; font.pixelSize: text.length > 6 ? 23 : 29; font.weight: Font.Bold; font.features: { "tnum": 1 }; text: total.sum ? root.money(total.sum.costo) : "—" }
                Column {
                    anchors.right: parent.right
                    anchors.rightMargin: 18
                    y: 42
                    EnTag { anchors.right: parent.right; text: total.sum ? root.tokens(total.sum.tokens) + " tokens" : "" }
                    EnTag { anchors.right: parent.right; text: total.sum && total.sum.mensajes !== undefined ? Number(total.sum.mensajes).toLocaleString(Qt.locale("es_MX"), "f", 0) + " mensajes" : "" }
                }
            }
        }
        // what each of the last days would have cost
        Card {
            id: daily
            readonly property var days: Array.from(ClaudeUsage.days).slice(-14)
            readonly property real peak: Math.max(0.01, ...days.map(d => Number(d.costo) || 0))
            readonly property real slot: (width - 28) / Math.max(1, days.length)
            x: 24
            y: 344
            width: 422
            height: 216
            EnText { x: 18; y: 14; font.pixelSize: 15; font.weight: Font.DemiBold; text: "Por día" }
            EnTag { visible: daily.days.length > 0; anchors.right: parent.right; anchors.rightMargin: 18; y: 18; text: (daily.days.length === 1 ? "Un día" : "Últimos " + daily.days.length + " días") + ", tope " + root.money(daily.peak) }
            EnText { visible: daily.days.length === 0; anchors.centerIn: parent; quiet: true; text: "Todavía no hay días que contar" }
            Repeater {
                model: 14
                Item {
                    id: bar
                    required property int index
                    readonly property var of: daily.days[index] || null
                    readonly property bool last: index === daily.days.length - 1
                    readonly property real tall: of ? Math.max(6, 126 * (Number(of.costo) || 0) / daily.peak) : 0
                    visible: of !== null
                    z: near.hovered ? 1 : 0
                    x: 14 + index * daily.slot
                    width: daily.slot
                    height: daily.height
                    Rectangle {
                        width: Math.min(40, parent.width - 6)
                        x: (parent.width - width) / 2
                        // one after another
                        height: bar.tall * Math.max(0, Math.min(1, grow.value * 1.6 - bar.index * 0.043))
                        y: 184 - height
                        radius: Math.min(8, width / 2, height / 2)
                        color: bar.last || near.hovered ? EnInk.sel : Qt.tint(EnInk.lift, Qt.alpha(EnInk.sel, 0.3))
                    }
                    EnTag { y: 190; width: parent.width; horizontalAlignment: Text.AlignHCenter; font.weight: bar.last ? Font.Bold : Font.Normal; color: bar.last ? EnInk.sel : EnInk.fg3; text: bar.of ? Number(String(bar.of.dia).slice(-2)) : "" }
                    HoverHandler { id: near }
                    Rectangle {
                        visible: near.hovered
                        x: Math.max(8 - bar.x, Math.min(daily.width - 8 - bar.x - width, (parent.width - width) / 2))
                        y: 184 - bar.tall - 26
                        width: cost.implicitWidth + 16
                        height: 22
                        radius: 11
                        color: EnInk.ground
                        EnText { id: cost; anchors.centerIn: parent; font.pixelSize: 11; font.weight: Font.DemiBold; text: bar.of ? root.money(bar.of.costo) : "" }
                    }
                }
            }
        }
        Card {
            id: parts
            readonly property var models: Array.from(ClaudeUsage.models).slice(0, 4)
            readonly property real sum: Math.max(0.01, Array.from(ClaudeUsage.models).reduce((a, m) => a + (Number(m.costo) || 0), 0))
            x: 458
            y: 344
            width: 298
            height: 216
            EnText { x: 18; y: 14; font.pixelSize: 15; font.weight: Font.DemiBold; text: "Por modelo" }
            EnText { visible: parts.models.length === 0; anchors.centerIn: parent; quiet: true; text: "Todavía no hay modelos" }
            Repeater {
                model: 4
                Item {
                    id: model
                    required property int index
                    readonly property var of: parts.models[index] || null
                    // fewer have more air
                    readonly property real slot: 160 / Math.max(1, parts.models.length)
                    visible: of !== null
                    x: 18
                    y: 44 + index * slot + (slot - 28) / 2
                    width: parent.width - 36
                    height: 28
                    EnText { width: parent.width - 124; text: model.of ? model.of.nombre : "" }
                    EnText { id: price; anchors.right: parent.right; font.weight: Font.DemiBold; font.features: { "tnum": 1 }; text: model.of ? root.money(model.of.costo) : "" }
                    EnTag { anchors.right: parent.right; anchors.rightMargin: 64; y: 2; text: model.of ? root.tokens(model.of.tokens) : "" }
                    EnLine { y: 22; width: parent.width; part: model.of ? (Number(model.of.costo) || 0) / parts.sum : 0 }
                }
            }
        }
    }
}
