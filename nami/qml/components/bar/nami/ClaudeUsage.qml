pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Claude usage, read from the «Consumo de Claude» plugin's own command so
// Nami shows the same numbers. The command keeps its own cache and asks the
// API at most every five minutes; Nami asks it every minute.
Singleton {
    id: root
    readonly property string bin: Quickshell.env("HOME") + "/.local/share/ryoku/plugins/claude-uso/bin/claude-uso"

    // how many bars are showing the usage; polling stops when none is
    property int users: 0
    property var data: null
    property string error: ""
    readonly property bool available: data !== null && data.plan && !data.plan.error
    readonly property var limits: available ? (data.plan.limites || []) : []
    readonly property var session: limits.length > 0 ? limits[0] : null
    readonly property var week: limits.length > 1 ? limits[1] : null
    readonly property string plan: available ? (data.plan.plan || "") : ""
    readonly property real warn: available ? Number(data.plan.aviso) || 75 : 75
    readonly property real crit: available ? Number(data.plan.critico) || 90 : 90
    readonly property var totals: data && data.local ? data.local.totales : null
    readonly property var days: data && data.local ? (data.local.dias || []) : []
    readonly property var models: data && data.local ? (data.local.modelos || []) : []

    function refresh() {
        if (!proc.running)
            proc.running = true;
    }

    Process {
        id: proc
        command: [root.bin, "--ttl", "300"]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    root.data = JSON.parse(text);
                    root.error = "";
                } catch (e) {
                    root.error = "No pude leer el consumo";
                }
            }
        }
        onExited: code => { if (code !== 0) root.error = "claude-uso terminó con código " + code; }
    }

    Timer {
        interval: 60000
        running: root.users > 0
        repeat: true
        triggeredOnStart: true
        onTriggered: root.refresh()
    }
}
