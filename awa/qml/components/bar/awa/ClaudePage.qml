import QtQuick
import Lithic

// Claude: the plan's limits and when they start again, what it would cost at API
// prices, day by day, and each model's part.
Item {
    id: root
    property bool live: false
    property bool calm: false
    readonly property var hints: [["R", "Actualizar"]]
    // once nothing moves: starting a program costs a frame
    onCalmChanged: if (live && calm) ClaudeUsage.refresh()
    function key(event) {
        if (event.key !== Qt.Key_R)
            return false;
        ClaudeUsage.refresh();
        return true;
    }
    readonly property string problem: ClaudeUsage.error || (ClaudeUsage.data && ClaudeUsage.data.plan ? String(ClaudeUsage.data.plan.error || "") : "")
    readonly property var limits: ClaudeUsage.limits.slice(0, 3)
    readonly property bool counted: ClaudeUsage.totals !== null
    readonly property real above: problem === "" ? 0 : 44
    implicitWidth: 720
    implicitHeight: above + (limits.length > 0 ? 128 : 96) + (counted ? 12 + 88 + 12 + 208 : 0)

    function money(v) {
        v = Number(v) || 0;
        return "$" + v.toFixed(v >= 100 ? 0 : 2);
    }
    function tokens(v) {
        v = Number(v) || 0;
        return v >= 1e6 ? Math.round(v / 1e6) + " M" : v >= 1e3 ? Math.round(v / 1e3) + " k" : String(v);
    }
    property real now: Date.now()
    Timer { interval: 30000; repeat: true; triggeredOnStart: true; running: root.visible && root.live; onTriggered: root.now = Date.now() }
    function resetIn(iso) {
        const ms = new Date(iso).getTime() - root.now;
        if (!isFinite(ms) || ms <= 0)
            return "";
        const h = Math.floor(ms / 3600000), m = Math.floor(ms % 3600000 / 60000);
        return "Se reinicia en " + (h >= 24 ? Math.floor(h / 24) + " d " + h % 24 + " h" : h > 0 ? h + " h " + m + " min" : m + " min");
    }

    AwText { visible: root.problem !== ""; x: 4; width: parent.width - 8; height: 32; verticalAlignment: Text.AlignVCenter; color: AwInk.amber; text: root.problem }
    AwCard {
        visible: root.limits.length === 0
        y: root.above
        width: parent.width
        height: 96
        AwText { anchors.centerIn: parent; quiet: true; text: "Todavía no hay datos del consumo" }
    }
    Row {
        y: root.above
        spacing: 12
        Repeater {
            model: root.limits
            AwCard {
                id: limit
                required property var modelData
                required property int index
                readonly property real pct: Number(modelData.pct) || 0
                readonly property bool alarm: pct >= ClaudeUsage.warn
                width: (720 - 12 * (root.limits.length - 1)) / root.limits.length
                height: 128
                AwText { x: 18; y: 14; width: parent.width - 36 - figure.width; font.pixelSize: 15; font.weight: Font.DemiBold; text: limit.modelData.nombre }
                AwTag { x: 18; y: 36; width: parent.width - 36 - figure.width; text: limit.index === 0 ? ClaudeUsage.plan : "" }
                Row {
                    id: figure
                    anchors.right: parent.right
                    anchors.rightMargin: 18
                    y: 4
                    AwText { id: big; font.pixelSize: 46; font.weight: Font.Bold; font.features: { "tnum": 1 }; color: limit.alarm ? AwInk.amber : AwInk.fg; text: String(Math.round(limit.pct)) }
                    AwText { anchors.baseline: big.baseline; font.pixelSize: 18; font.weight: Font.DemiBold; quiet: true; text: "%" }
                }
                AwLine { x: 18; y: 74; width: parent.width - 36; part: limit.pct / 100; alarm: limit.alarm }
                AwText { x: 18; y: 94; font.pixelSize: 12; color: AwInk.fg2; text: root.resetIn(limit.modelData.reinicio) }
                AwText { anchors.right: parent.right; anchors.rightMargin: 18; y: 94; font.pixelSize: 12; quiet: true; text: "Queda " + Math.max(0, 100 - Math.round(limit.pct)) + "%" }
            }
        }
    }
    Row {
        visible: root.counted
        y: root.above + (root.limits.length > 0 ? 140 : 108)
        spacing: 12
        Repeater {
            model: [["hoy", "Hoy, a precio de API", "today"], ["semana", "Semana, a precio de API", "date_range"], ["mes", "Mes, a precio de API", "calendar_month"]]
            AwCard {
                id: total
                required property var modelData
                readonly property var sum: ClaudeUsage.totals ? ClaudeUsage.totals[modelData[0]] : null
                width: 232
                height: 88
                Glyph { x: 18; y: 10; name: total.modelData[2]; size: 17; ink: AwInk.sel }
                AwText { x: 42; y: 12; font.pixelSize: 12; color: AwInk.fg2; text: total.modelData[1] }
                AwText { x: 18; y: 32; font.pixelSize: 28; font.weight: Font.Bold; font.features: { "tnum": 1 }; text: total.sum ? root.money(total.sum.costo) : "—" }
                Column {
                    anchors.right: parent.right
                    anchors.rightMargin: 18
                    y: 36
                    AwTag { anchors.right: parent.right; text: total.sum ? root.tokens(total.sum.tokens) + " tokens" : "" }
                    AwTag { anchors.right: parent.right; text: total.sum && total.sum.mensajes !== undefined ? Number(total.sum.mensajes).toLocaleString(Qt.locale("es_MX"), "f", 0) + " mensajes" : "" }
                }
            }
        }
    }
    // what each of the last days would have cost
    AwCard {
        id: daily
        visible: root.counted
        readonly property var days: Array.from(ClaudeUsage.days).slice(-14)
        readonly property real peak: Math.max(0.01, ...days.map(d => Number(d.costo) || 0))
        y: root.height - 208
        width: 410
        height: 208
        AwText { x: 18; y: 14; font.pixelSize: 15; font.weight: Font.DemiBold; text: "Por día" }
        AwTag { anchors.right: parent.right; anchors.rightMargin: 18; y: 17; text: "Últimos " + daily.days.length + " días, tope " + root.money(daily.peak) }
        Repeater {
            model: daily.days
            Item {
                id: bar
                required property var modelData
                required property int index
                readonly property real slot: (410 - 28) / Math.max(1, daily.days.length)
                readonly property bool last: index === daily.days.length - 1
                x: 14 + index * slot
                width: slot
                height: 208
                Rectangle { x: 3; width: parent.width - 6; height: Math.max(4, 122 * (Number(bar.modelData.costo) || 0) / daily.peak); y: 176 - height; radius: 5; color: bar.last || near.hovered ? AwInk.sel : Qt.tint(AwInk.lift, Qt.alpha(AwInk.sel, 0.3)) }
                AwTag { y: 182; width: parent.width; horizontalAlignment: Text.AlignHCenter; color: bar.last ? AwInk.sel : AwInk.fg3; text: String(Number(String(bar.modelData.dia).slice(-2))) }
                HoverHandler { id: near }
                Rectangle { visible: near.hovered; z: 2; x: Math.max(-bar.x + 8, Math.min(394 - bar.x - width, (parent.width - width) / 2)); y: 40; width: cost.implicitWidth + 14; height: 22; radius: 11; color: AwInk.ground; AwText { id: cost; anchors.centerIn: parent; font.pixelSize: 11; font.weight: Font.DemiBold; text: root.money(bar.modelData.costo) } }
            }
        }
    }
    AwCard {
        id: parts
        visible: root.counted
        readonly property var models: Array.from(ClaudeUsage.models).slice(0, 4)
        readonly property real sum: Math.max(0.01, ClaudeUsage.models.reduce((a, m) => a + (Number(m.costo) || 0), 0))
        x: 422
        y: root.height - 208
        width: 298
        height: 208
        AwText { x: 18; y: 14; font.pixelSize: 15; font.weight: Font.DemiBold; text: "Por modelo" }
        Column {
            x: 18
            y: 44
            width: parent.width - 36
            Repeater {
                model: parts.models
                Item {
                    id: model
                    required property var modelData
                    width: parent.width
                    height: 38
                    AwText { font.pixelSize: 13; text: model.modelData.nombre }
                    AwText { anchors.right: parent.right; font.pixelSize: 13; font.weight: Font.DemiBold; font.features: { "tnum": 1 }; text: root.money(model.modelData.costo) }
                    AwTag { anchors.right: parent.right; anchors.rightMargin: 62; y: 2; text: root.tokens(model.modelData.tokens) }
                    AwLine { y: 21; width: parent.width; part: (Number(model.modelData.costo) || 0) / parts.sum }
                }
            }
        }
    }
}
