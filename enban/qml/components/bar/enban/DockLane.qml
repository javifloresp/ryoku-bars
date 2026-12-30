import QtQuick
import shell.services as Ryoku
import Ryoku.Ui.Singletons

// What the desktop's dock takes of the bottom edge. The dock does not say
// whether it is up, so this asks what it asks itself. The one thing it cannot
// know is the pointer calling it over a window: then the dock lies on top.
QtObject {
    id: root
    property string screenName: ""
    readonly property bool fullscreen: Wm.outputHasFullscreen(screenName) === true
    readonly property bool here: Ryoku.Dock.cfg("enabled", false) === true && Ryoku.Dock.design !== "none" && Ryoku.Dock.resolvedEdge() === "bottom"
    readonly property bool bare: {
        if (!Ryoku.Dock.cfg("revealOnEmpty", true))
            return false;
        const mine = Array.from(Wm.workspaces || []).find(w => w.active === true && String(w.output || "") === screenName);
        return mine !== undefined && !Array.from(Wm.windows || []).some(w => String(w.workspace) === String(mine.id));
    }
    readonly property bool up: here && (!Ryoku.Dock.cfg("autohide", false) || (!fullscreen && (bare || !Ryoku.Dock.anyFocused)))
    // as its row adds it up: the pinned, a line, and the others that are open
    readonly property real wide: {
        const size = Math.max(28, Math.min(72, Number(Ryoku.Dock.cfg("size", 44)))) + 2, gap = Math.max(10, Math.round(size * 0.35));
        const pins = Array.from(Ryoku.Dock.pinnedOrStarter()), open = new Set(Array.from(Ryoku.Dock.clients).map(c => c.className).filter(c => c && !pins.includes(c)));
        const chip = Ryoku.Dock.cfg("media", false) && Ryoku.Media.present ? 200 : 0;
        return Math.max(0, (pins.length + open.size) * (size + gap) - gap) + (pins.length && open.size ? 15 + gap : 0) + chip;
    }
}
