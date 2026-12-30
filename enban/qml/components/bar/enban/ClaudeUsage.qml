pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Claude usage, read from the «Consumo de Claude» plugin's own command so
// Enban shows the same numbers. The command keeps its own cache and asks the
// API at most every five minutes; Enban asks it every minute.
Singleton {
    id: root
    readonly property string bin: Quickshell.env("HOME") + "/.local/share/ryoku/plugins/claude-uso/bin/claude-uso"

    readonly property string folder: Prefs.s.claudeFolder.replace(/^~/, Quickshell.env("HOME"))
    onFolderChanged: { root.data = null; if (root.users > 0) again.restart(); }

    // how many bars and pages are showing the usage; polling stops when none is
    property int users: 0
    property var data: null
    property string error: ""
    // an expired session still carries its last figures
    readonly property bool available: data !== null && data.plan && (data.plan.limites || []).length > 0
    readonly property var limits: available ? (data.plan.limites || []) : []
    readonly property var session: limits.length > 0 ? limits[0] : null
    readonly property var week: limits.length > 1 ? limits[1] : null
    readonly property string plan: available ? [data.plan.plan, data.plan.lado].filter(s => s).join(" · ") : ""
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
        // without the plugin it says so, and does not fail to start every minute
        command: ["sh", "-c", "[ -x \"$0\" ] || exit 127; exec \"$0\" --ttl 300", root.bin]
        // the plugin keeps one cache for whichever account it picked last, so a
        // fixed account keeps its own
        environment: root.folder === "" ? ({}) : ({ CLAUDE_CONFIG_DIR: root.folder, XDG_RUNTIME_DIR: Quickshell.env("XDG_RUNTIME_DIR") + "/enban" })
        stdout: StdioCollector {
            onStreamFinished: {
                if (text.trim() === "")
                    return;
                try {
                    root.data = JSON.parse(text);
                    root.error = "";
                } catch (e) {
                    root.error = "No pude leer el consumo";
                }
            }
        }
        onExited: code => { if (code !== 0) root.error = code === 127 ? "Falta el plugin «Consumo de Claude»" : "claude-uso terminó con código " + code; }
    }

    Timer { id: again; interval: 300; onTriggered: proc.running ? again.restart() : root.refresh() }
    Timer {
        interval: 60000
        running: root.users > 0
        repeat: true
        triggeredOnStart: true
        onTriggered: root.refresh()
    }
}
