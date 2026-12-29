pragma Singleton
import QtQuick
import Quickshell
import shell.services as Ryoku

// What the bar takes from the song: its cover, its colour and its bass.
Singleton {
    id: root
    readonly property var player: Ryoku.Media.player
    readonly property string cover: player ? String(Ryoku.Music.coverFor(player) || "") : ""

    // the liveliest colour of the cover, light enough to be read
    ColorQuantizer { id: quant; source: root.cover; depth: 3; rescaleSize: 48 }
    property color accent: {
        let best = null, most = 0.14;
        for (const c of quant.colors) {
            const worth = c.hslSaturation * (1 - Math.abs(c.hslLightness - 0.55));
            if (worth > most) {
                most = worth;
                best = c;
            }
        }
        return best ? Qt.hsla(best.hslHue, Math.min(0.85, best.hslSaturation), Math.max(0.68, best.hslLightness), 1) : AwInk.sel;
    }
    Behavior on accent { ColorAnimation { duration: Prefs.ms(450) } }

    // from 0 to 1, while someone keeps Ryoku.AudioBars listening
    readonly property real bass: {
        const all = Ryoku.AudioBars.levels;
        return Ryoku.AudioBars.active && all.length > 3 ? Math.min(1, (all[0] + all[1] + all[2] + all[3]) / 4) : 0;
    }
}
