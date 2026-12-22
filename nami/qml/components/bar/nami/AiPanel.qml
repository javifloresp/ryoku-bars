import QtQuick
import shell.services as Ryoku

// Claude usage: the plan's limits with when they reset, money spent at API
// prices (today, week, month), the last two weeks as bars, and by model.
Item {
    id: root
    implicitWidth: 380
    implicitHeight: col.implicitHeight

    onVisibleChanged: if (visible) ClaudeUsage.refresh()

    function money(v) {
        return "$" + (Number(v) || 0).toFixed((Number(v) || 0) >= 100 ? 0 : 2);
    }
    function tokens(v) {
        v = Number(v) || 0;
        return v >= 1e9 ? (v / 1e9).toFixed(1) + " B" : v >= 1e6 ? (v / 1e6).toFixed(1) + " M"
            : v >= 1e3 ? Math.round(v / 1e3) + " k" : String(v);
    }
    function resetIn(iso) {
        const ms = new Date(iso).getTime() - Date.now();
        if (!isFinite(ms) || ms <= 0) return "";
        const h = Math.floor(ms / 3600000), m = Math.floor(ms % 3600000 / 60000);
        return "se reinicia en " + (h >= 24 ? Math.floor(h / 24) + " d " + (h % 24) + " h" : h > 0 ? h + " h " + m + " min" : m + " min");
    }
    function levelColor(pct) {
        return pct >= ClaudeUsage.crit ? Ryoku.Theme.error
            : pct >= ClaudeUsage.warn ? Ryoku.Theme.tertiary : Ryoku.Theme.primary;
    }

    Column {
        id: col
        width: parent.width
        spacing: 14

        Row {
            width: parent.width
            spacing: 8
            Glyph { anchors.verticalCenter: parent.verticalCenter; text: "auto_awesome"; size: 20; filled: true; color: Ryoku.Theme.primary }
            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: "Claude"
                color: Ryoku.Theme.onSurface
                font.family: Ryoku.Theme.fontPrimary
                font.pixelSize: 16
                font.weight: Font.DemiBold
            }
            Rectangle {
                anchors.verticalCenter: parent.verticalCenter
                visible: ClaudeUsage.plan.length > 0
                width: planText.implicitWidth + 14
                height: 22
                radius: 11
                color: Prefs.card
                Text {
                    id: planText
                    anchors.centerIn: parent
                    text: ClaudeUsage.plan
                    color: Ryoku.Theme.onSurfaceVariant
                    font.family: Ryoku.Theme.fontPrimary
                    font.pixelSize: 11
                }
            }
        }

        Text {
            visible: ClaudeUsage.error.length > 0 || (ClaudeUsage.data && ClaudeUsage.data.plan && ClaudeUsage.data.plan.error)
            width: parent.width
            wrapMode: Text.Wrap
            text: ClaudeUsage.error || (ClaudeUsage.data && ClaudeUsage.data.plan ? String(ClaudeUsage.data.plan.error || "") : "")
            color: Ryoku.Theme.error
            font.family: Ryoku.Theme.fontPrimary
            font.pixelSize: 12
        }

        // plan limits
        Repeater {
            model: ClaudeUsage.limits
            Column {
                id: lim
                required property var modelData
                readonly property real pct: Number(modelData.pct) || 0
                width: col.width
                spacing: 6
                Row {
                    width: parent.width
                    Text {
                        width: parent.width - pctText.implicitWidth
                        text: lim.modelData.nombre
                        color: Ryoku.Theme.onSurface
                        font.family: Ryoku.Theme.fontPrimary
                        font.pixelSize: 13
                        font.weight: lim.modelData.activo ? Font.DemiBold : Font.Normal
                    }
                    Text {
                        id: pctText
                        text: Math.round(lim.pct) + " %"
                        color: root.levelColor(lim.pct)
                        font.family: Ryoku.Theme.fontPrimary
                        font.pixelSize: 13
                        font.weight: Font.DemiBold
                        font.features: { "tnum": 1 }
                    }
                }
                Rectangle {
                    width: parent.width
                    height: 8
                    radius: 4
                    color: Prefs.card
                    Rectangle {
                        height: parent.height
                        radius: 4
                        width: Math.max(lim.pct > 0 ? height : 0, parent.width * Math.min(1, lim.pct / 100))
                        color: root.levelColor(lim.pct)
                        Behavior on width { NumberAnimation { duration: Motion.spatialMs; easing.type: Easing.BezierSpline; easing.bezierCurve: Motion.spatial } }
                    }
                }
                Text {
                    text: root.resetIn(lim.modelData.reinicio)
                    color: Ryoku.Theme.onSurfaceVariant
                    font.family: Ryoku.Theme.fontPrimary
                    font.pixelSize: 11
                }
            }
        }

        // spend at API prices
        Row {
            visible: ClaudeUsage.totals !== null
            width: parent.width
            spacing: 8
            Repeater {
                model: [{ k: "hoy", l: "Hoy" }, { k: "semana", l: "Semana" }, { k: "mes", l: "Mes" }]
                Rectangle {
                    id: tot
                    required property var modelData
                    readonly property var t: ClaudeUsage.totals ? ClaudeUsage.totals[modelData.k] : null
                    width: (col.width - 16) / 3
                    height: 62
                    radius: 14
                    color: Prefs.card
                    Column {
                        anchors.left: parent.left
                        anchors.leftMargin: 12
                        anchors.verticalCenter: parent.verticalCenter
                        spacing: 1
                        Text {
                            text: tot.modelData.l
                            color: Ryoku.Theme.onSurfaceVariant
                            font.family: Ryoku.Theme.fontPrimary
                            font.pixelSize: 11
                        }
                        Text {
                            text: tot.t ? root.money(tot.t.costo) : "—"
                            color: Ryoku.Theme.onSurface
                            font.family: Ryoku.Theme.fontPrimary
                            font.pixelSize: 17
                            font.weight: Font.DemiBold
                        }
                        Text {
                            text: tot.t ? root.tokens(tot.t.tokens) + " tokens" : ""
                            color: Ryoku.Theme.outline
                            font.family: Ryoku.Theme.fontPrimary
                            font.pixelSize: 10
                        }
                    }
                }
            }
        }

        // last 14 days
        Item {
            visible: ClaudeUsage.days.length > 0
            width: parent.width
            height: 64
            readonly property real peak: Math.max(0.01, ...ClaudeUsage.days.map(d => Number(d.costo) || 0))
            Row {
                anchors.fill: parent
                anchors.bottomMargin: 14
                spacing: 4
                Repeater {
                    model: ClaudeUsage.days
                    Item {
                        id: bar
                        required property var modelData
                        required property int index
                        width: (parent.width - 4 * (ClaudeUsage.days.length - 1)) / ClaudeUsage.days.length
                        height: parent.height
                        Rectangle {
                            anchors.bottom: parent.bottom
                            width: parent.width
                            height: Math.max(3, parent.height * (Number(bar.modelData.costo) || 0) / bar.parent.parent.peak)
                            radius: 3
                            color: bar.index === ClaudeUsage.days.length - 1 ? Ryoku.Theme.primary : Ryoku.Theme.secondaryContainer
                            opacity: (Number(bar.modelData.costo) || 0) > 0 ? 1 : 0.4
                        }
                    }
                }
            }
            Text {
                anchors.left: parent.left
                anchors.bottom: parent.bottom
                text: "Últimos " + ClaudeUsage.days.length + " días, a precio de API"
                color: Ryoku.Theme.outline
                font.family: Ryoku.Theme.fontPrimary
                font.pixelSize: 10
            }
        }

        // by model
        Repeater {
            model: ClaudeUsage.models
            Row {
                id: mod
                required property var modelData
                width: col.width
                Text {
                    width: parent.width - mcost.implicitWidth
                    text: mod.modelData.nombre + "  ·  " + root.tokens(mod.modelData.tokens)
                    color: Ryoku.Theme.onSurfaceVariant
                    font.family: Ryoku.Theme.fontPrimary
                    font.pixelSize: 12
                }
                Text {
                    id: mcost
                    text: root.money(mod.modelData.costo)
                    color: Ryoku.Theme.onSurface
                    font.family: Ryoku.Theme.fontPrimary
                    font.pixelSize: 12
                }
            }
        }
    }
}
