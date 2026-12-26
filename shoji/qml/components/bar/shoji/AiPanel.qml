import QtQuick

// Claude: the plan's limits and when they reset, what it would cost at API
// prices, and each model's part.
Column {
    id: root
    spacing: 12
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

    SjHead { title: "Tu plan"; note: ClaudeUsage.plan }
    SjText { visible: root.problem !== ""; width: parent.width; wrapMode: Text.Wrap; color: SjInk.amber; text: root.problem }
    Repeater {
        model: ClaudeUsage.limits
        Column {
            id: limit
            required property var modelData
            readonly property real pct: Number(modelData.pct) || 0
            readonly property bool alarm: pct >= ClaudeUsage.warn
            width: root.width
            spacing: 6
            Item {
                width: parent.width
                height: 24
                SjText { anchors.bottom: parent.bottom; text: limit.modelData.nombre }
                SjText { anchors.right: parent.right; anchors.bottom: parent.bottom; font.pixelSize: 19; color: limit.alarm ? SjInk.amber : SjInk.fg; text: Math.round(limit.pct) + " %" }
            }
            SjLine { width: parent.width; part: limit.pct / 100; alarm: limit.alarm }
            SjText { quiet: true; font.pixelSize: 11; text: root.resetIn(limit.modelData.reinicio) }
        }
    }
    SjHead { visible: ClaudeUsage.totals !== null; title: "A precio de API"; note: ClaudeUsage.days.length + " días" }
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
                spacing: 2
                SjTag { text: total.modelData.name }
                SjText { font.pixelSize: 19; text: total.sum ? root.money(total.sum.costo) : "—" }
                SjText { quiet: true; font.pixelSize: 11; text: total.sum ? root.tokens(total.sum.tokens) + " tokens" : "" }
            }
        }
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
                Rectangle { visible: row.index > 0; width: parent.width; height: 1; color: SjInk.lift }
                SjText { anchors.verticalCenter: parent.verticalCenter; text: row.modelData.nombre }
                SjText { anchors.right: parent.right; anchors.rightMargin: 78; anchors.verticalCenter: parent.verticalCenter; quiet: true; font.pixelSize: 12; text: root.tokens(row.modelData.tokens) }
                SjText { anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter; text: root.money(row.modelData.costo) }
            }
        }
    }
}
