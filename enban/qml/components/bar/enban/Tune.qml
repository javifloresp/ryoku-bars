pragma Singleton
import QtQuick
import Quickshell
import shell.services as Ryoku
import Lithic

// What plays, and what the records are drawn from: one reading of the sound and
// one angle for all of them, so two records never disagree.
Singleton {
    id: root
    readonly property var player: Ryoku.Media.player
    readonly property bool playing: Ryoku.Media.playing === true
    readonly property string cover: player ? String(Ryoku.Music.coverFor(player) || "") : ""
    readonly property string title: player ? player.trackTitle || "Sin título" : "Nada sonando"
    readonly property string artist: player ? Ryoku.Theme.joinArtists(player.trackArtists, player.trackArtist) : ""
    readonly property real length: player && player.lengthSupported ? Number(player.length) || 0 : 0

    // the liveliest colour of the cover, light enough to be read
    ColorQuantizer { id: quant; source: root.cover; depth: 3; rescaleSize: 48 }
    readonly property color accent: {
        let best = null, most = 0.14;
        for (const c of quant.colors) {
            const worth = c.hslSaturation * (1 - Math.abs(c.hslLightness - 0.55));
            if (worth > most) {
                most = worth;
                best = c;
            }
        }
        return best ? Qt.hsla(best.hslHue, Math.min(0.85, best.hslSaturation), Math.max(0.68, best.hslLightness), 1) : EnInk.sel;
    }

    readonly property int rays: 60
    property var heat: new Array(rays).fill(0)
    // the turn of the record, in degrees; it takes a moment to start and to stop
    property real angle: 0
    property real pace: 0
    property bool flat: true

    // who is showing it. With nobody looking nothing is read or turned
    property var eyes: []
    function watch(who, on) {
        const rest = eyes.filter(e => e !== who);
        eyes = on ? rest.concat([who]) : rest;
    }
    readonly property bool visible: eyes.length > 0
    readonly property bool listening: visible && playing && !Lithic.reduceMotion
    onListeningChanged: Ryoku.AudioBars.setActive(root, listening)
    Timer {
        interval: 33
        repeat: true
        running: root.visible && (root.listening || !root.flat || root.pace > 0)
        onTriggered: {
            const src = Ryoku.AudioBars.levels, n = root.listening ? src.length : 0;
            let peak = 0;
            root.heat = root.heat.map((was, i) => {
                // the bass below, the same on both sides
                const at = 1 - Math.abs(i - root.rays / 2) / (root.rays / 2);
                const want = n > 0 ? Math.min(1, (Number(src[Math.floor((1 - at) * (n * 0.8 - 1))]) || 0) * 1.5) : 0;
                const now = was + (want - was) * (want > was ? 0.5 : 0.16);
                peak = Math.max(peak, now);
                return now < 0.004 ? 0 : now;
            });
            root.flat = peak < 0.004;
            root.pace += ((root.listening ? 0.55 : 0) - root.pace) * 0.07;
            if (!root.listening && root.pace < 0.01)
                root.pace = 0;
            root.angle = (root.angle + root.pace) % 360;
        }
    }
}
