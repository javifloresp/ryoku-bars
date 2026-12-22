import QtQuick
import Lithic

// Claude: the plan's limits and when they reset, what it would cost at API
// prices, the last two weeks, and each model's part.
Column {
    id: root
    spacing: 13
    onVisibleChanged: if (visible) ClaudeUsage.refresh()

    readonly property string problem: ClaudeUsage.error
        || (ClaudeUsage.data && ClaudeUsage.data.plan ? String(ClaudeUsage.data.plan.error || "") : "")

    function money(v) {
        v = Number(v) || 0;
        return "$" + v.toFixed(v >= 100 ? 0 : 2);
    }
    function tokens(v) {
        v = Number(v) || 0;
        return v >= 1e6 ? Math.round(v / 1e6) + " M" : v >= 1e3 ? Math.round(v / 1e3) + " k" : String(v);
    }
    function resetIn(iso) {
        const ms = new Date(iso).getTime() - Date.now();
        if (!isFinite(ms) || ms <= 0)
            return "";
        const h = Math.floor(ms / 3600000), m = Math.floor(ms % 3600000 / 60000);
        return "se reinicia en " + (h >= 24 ? Math.floor(h / 24) + " d " + h % 24 + " h" : h > 0 ? h + " h " + m + " min" : m + " min");
    }

    Heading { title: "Tu plan"; mark: ClaudeUsage.plan }
    Label {
        visible: root.problem !== ""
        width: parent.width
        wrapMode: Text.Wrap
        ink: Lithic.amber
        text: root.problem
    }
    Repeater {
        model: ClaudeUsage.limits
        Column {
            id: limit
            required property var modelData
            readonly property real pct: Number(modelData.pct) || 0
            readonly property color ink: pct >= ClaudeUsage.warn ? Lithic.amber : Lithic.fg
            width: root.width
            spacing: 6
            Item {
                width: parent.width
                height: 24
                Label { anchors.bottom: parent.bottom; typeRole: "body"; text: limit.modelData.nombre }
                Text {
                    anchors.right: parent.right
                    anchors.bottom: parent.bottom
                    text: Math.round(limit.pct) + " %"
                    color: limit.ink
                    font.family: Lithic.font.sans
                    font.pixelSize: 21
                    font.weight: Font.Bold
                    font.features: { "tnum": 1 }
                    renderType: Text.NativeRendering
                }
            }
            BladeMeter { width: parent.width; value: limit.pct / 100; alertAt: ClaudeUsage.warn / 100; bladeInk: Lithic.gold }
            Label { typeRole: "monoSm"; inkRole: "fg3"; text: root.resetIn(limit.modelData.reinicio) }
        }
    }

    Item { width: 1; height: 4 }
    Heading { visible: ClaudeUsage.totals !== null; title: "A precio de API"; mark: ClaudeUsage.days.length + " días" }
    Row {
        visible: ClaudeUsage.totals !== null
        width: parent.width
        Repeater {
            model: [{ key: "hoy", name: "Hoy" }, { key: "semana", name: "Semana" }, { key: "mes", name: "Mes" }]
            Column {
                id: total
                required property var modelData
                readonly property var sum: ClaudeUsage.totals ? ClaudeUsage.totals[modelData.key] : null
                width: root.width / 3
                spacing: 3
                Tag { text: total.modelData.name }
                Text {
                    text: total.sum ? root.money(total.sum.costo) : "—"
                    color: Lithic.fg
                    font.family: Lithic.font.sans
                    font.pixelSize: 21
                    font.weight: Font.Bold
                    renderType: Text.NativeRendering
                }
                Label { typeRole: "monoSm"; inkRole: "fg3"; text: total.sum ? root.tokens(total.sum.tokens) + " tokens" : "" }
            }
        }
    }
    Item {
        id: fortnight
        visible: ClaudeUsage.days.length > 0
        width: parent.width
        height: 64
        readonly property real peak: Math.max(0.01, ...ClaudeUsage.days.map(d => Number(d.costo) || 0))
        readonly property real pitch: width / Math.max(1, ClaudeUsage.days.length)
        Repeater {
            model: ClaudeUsage.days
            Item {
                id: day
                required property var modelData
                required property int index
                readonly property bool today: index === ClaudeUsage.days.length - 1
                x: index * fortnight.pitch
                width: fortnight.pitch - 5
                height: 63
                CutRect {
                    anchors.bottom: parent.bottom
                    width: parent.width
                    height: Math.max(2, day.height * (Number(day.modelData.costo) || 0) / fortnight.peak)
                    cut: 0
                    cutTopRight: Math.min(5, height / 2)
                    fill: day.today ? Lithic.gold : dayHover.hovered ? Lithic.fg2 : Lithic.field
                    strokeColor: Lithic.vein
                    strokeWidth: day.today ? 0 : 1
                }
                HoverHandler { id: dayHover }
                Tag {
                    visible: dayHover.hovered
                    anchors.horizontalCenter: parent.horizontalCenter
                    y: -10
                    ink: Lithic.fg
                    text: day.modelData.dia.slice(8) + " · " + root.money(day.modelData.costo)
                }
            }
        }
        Rectangle { y: 63; width: parent.width; height: 1; color: Lithic.vein }
    }
    Column {
        width: parent.width
        Repeater {
            model: ClaudeUsage.models
            Item {
                id: row
                required property var modelData
                required property int index
                width: root.width
                height: 28
                Rectangle { visible: row.index > 0; width: parent.width; height: 1; color: Lithic.vein }
                Label { anchors.verticalCenter: parent.verticalCenter; typeRole: "body"; inkRole: "fg2"; text: row.modelData.nombre }
                Label { anchors.right: parent.right; anchors.rightMargin: 78; anchors.verticalCenter: parent.verticalCenter; typeRole: "monoSm"; inkRole: "fg3"; text: root.tokens(row.modelData.tokens) }
                Label { anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter; typeRole: "body"; numeric: true; text: root.money(row.modelData.costo) }
            }
        }
    }
}
