pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Who works in Tsuba and who waits for you, from the file Tsuba leaves in its
// state folder (docs/plugins.md there, «Los agentes de ahora»).
Singleton {
    id: root
    readonly property string state: Quickshell.env("XDG_STATE_HOME") || Quickshell.env("HOME") + "/.local/state"

    property var data: null
    readonly property bool present: data !== null
    readonly property var agents: data && Array.isArray(data.agentes) ? data.agentes.filter(a => a) : []
    // an error needs you as much as a question does
    readonly property var waiting: agents.filter(a => a.estado === "espera" || a.estado === "error")
    readonly property var working: agents.filter(a => a.estado === "trabaja")
    readonly property var finished: agents.filter(a => a.estado === "listo")

    // brings Tsuba to the front, at the agent's pane if there is one
    function open(agent) {
        if (agent && data.comando)
            Quickshell.execDetached([data.comando, "ir", agent.pane]);
        else
            Quickshell.execDetached(["gtk-launch", "tsuba"]);
    }

    // the clock the ages are read against; it only runs while they show
    property bool dated: false
    property real now: Date.now() / 1000
    Timer { interval: 15000; repeat: true; triggeredOnStart: true; running: root.dated; onTriggered: root.now = Date.now() / 1000 }
    function age(since) {
        const m = Math.max(0, Math.floor((root.now - since) / 60));
        return m < 1 ? "ahora" : m < 60 ? m + " min" : m < 1440 ? Math.floor(m / 60) + " h" : Math.floor(m / 1440) + " d";
    }

    // a file that is not there cannot be watched: until Tsuba leaves it, it is looked for
    Timer { interval: 20000; repeat: true; running: !root.present && Prefs.s.showTsuba; onTriggered: file.reload() }
    FileView {
        id: file
        path: root.state + "/tsuba/agentes/ahora.json"
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
        onLoaded: {
            try {
                root.data = JSON.parse(text());
            } catch (e) {
                root.data = null;
            }
        }
    }
}
