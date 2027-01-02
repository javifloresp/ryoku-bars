pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Where the sound goes. The sending is done by the program `envio`, that keeps
// going without the bar; here it is only asked and read.
Singleton {
    id: root
    // the program is not part of the bar: without it there is nothing to choose
    property bool here: false
    Process { running: true; command: ["test", "-x", Quickshell.env("HOME") + "/.local/bin/envio"]; onExited: code => { root.here = code === 0; if (root.here) file.reload(); } }
    // every place, in the order they are shown
    readonly property var places: [
        { key: "monitor", name: "Monitor", icon: "desktop_windows", late: 0 },
        { key: "homepod", name: "HomePod", icon: "speaker_group", late: 2 },
        { key: "tv", name: "TV", icon: "tv", late: 0.6 }
    ]
    // what the television shows
    readonly property var views: [
        { key: "fondos", name: "Fondos" },
        { key: "viaje", name: "Viaje" },
        { key: "escritorio", name: "Escritorio" }
    ]
    readonly property string view: said.vista || "fondos"
    function show(key) { Quickshell.execDetached([Quickshell.env("HOME") + "/.local/bin/envio", "vista", key]); }
    // what the program says: { destino, fase: listo | conectando | falla, detalle }
    property var said: ({})
    readonly property string at: said.destino || "monitor"
    readonly property bool busy: said.fase === "conectando"
    readonly property bool failed: said.fase === "falla"
    readonly property bool away: here && at !== "monitor"
    readonly property var place: places.find(p => p.key === at) || places[0]
    readonly property string line: failed ? said.detalle || "Se cortó el envío. Tócalo para intentar otra vez." : busy ? said.detalle || "Conectando con " + place.name + "…" : ""

    function to(key) {
        if (key === at && !failed)
            return;
        Quickshell.execDetached([Quickshell.env("HOME") + "/.local/bin/envio", key]);
        again.interval = 150;
    }
    function read(text) {
        try { root.said = JSON.parse(text); } catch (e) { root.said = {}; }
    }
    // a file that is not there yet cannot be watched: it is looked for now and then
    Timer { id: again; interval: 3000; repeat: true; onTriggered: file.reload() }
    FileView {
        id: file
        path: (Quickshell.env("XDG_RUNTIME_DIR") || "/tmp") + "/envio/estado.json"
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
        onLoaded: { again.stop(); root.read(text()); }
        onLoadFailed: { root.said = {}; if (root.here) again.start(); }
    }
}
