pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// The wallpapers Ryogami keeps, with the small pictures it already made of them,
// and which one is up. Nothing is read until somebody looks.
Singleton {
    id: root
    property bool wanted: false
    // { path, name, video, thumb, hue, wide, tall }
    property var all: []
    property string current: ""
    // the one on its way, and whether the last one could not be put
    property string going: ""
    property bool failed: false

    readonly property string home: Quickshell.env("HOME") || ""
    readonly property string store: (Quickshell.env("XDG_CACHE_HOME") || home + "/.cache") + "/ryogami/"
    function whole(path) { return String(path || "").replace(/^~(?=\/)/, home); }
    // "moewalls-train-sunset.mp4" is read "Train sunset"
    function title(file) {
        const words = String(file).replace(/\.[^.]+$/, "").replace(/^moewalls-/, "").replace(/[-_]+/g, " ").trim();
        return words.charAt(0).toUpperCase() + words.slice(1);
    }

    function put(path) {
        if (!path || setter.running)
            return;
        failed = false;
        going = path;
        setter.command = ["ryogami", "wallpaper", "set", path];
        setter.running = true;
    }
    Process {
        id: setter
        onExited: code => {
            root.failed = code !== 0;
            if (code === 0)
                root.current = root.going;
            root.going = "";
        }
    }

    FileView {
        path: root.wanted ? root.store + "wallpaper/index.json" : ""
        watchChanges: true
        blockLoading: true
        printErrors: false
        onFileChanged: reload()
        // half written, it waits for the rest
        onLoaded: {
            let said;
            try {
                said = JSON.parse(text()) || {};
            } catch (e) {
                return;
            }
            root.all = Object.values(said).filter(w => w && w.path).map(w => ({
                path: root.whole(w.path), name: root.title(w.name || w.key), video: w.type === "video",
                thumb: root.whole(w.thumb || w.thumb_sm), hue: Number(w.hue), wide: Number(w.width) || 0, tall: Number(w.height) || 0
            })).sort((a, b) => a.name.localeCompare(b.name));
        }
    }
    FileView {
        path: root.wanted ? root.store + "outputs.json" : ""
        watchChanges: true
        blockLoading: true
        printErrors: false
        onFileChanged: reload()
        onLoaded: {
            try {
                const said = JSON.parse(text()) || {}, one = said["*"] || Object.values(said)[0];
                if (one && one.path)
                    root.current = root.whole(one.path);
            } catch (e) {}
        }
    }
}
