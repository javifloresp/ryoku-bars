pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import shell.services as Ryoku

// Keeps the audio bars alive. Ryoku's cava feed can get stuck delivering
// nothing (seen on 2026-12-22, right after boot): music plays, every level is
// zero, and only a new capture brings it back. When that lasts, Nami drops the
// feed's owners for a moment so cava is opened again. A muted player looks the
// same from here, so it tries three times, further apart each time, and starts
// over once there is sound.
Singleton {
    id: root

    // how many bars are on screen; nothing is watched when none is
    property int users: 0
    property int flatSeconds: 0
    property int tries: 0
    property var held: []
    readonly property var waits: [8, 30, 120]
    // Whether something is sounding. The player's word is not enough: Chromium can
    // say "paused" while a tab plays, so an open playback stream counts too. At
    // rest the bars are flat anyway.
    readonly property bool sounding: Ryoku.Media.playing === true || Ryoku.Audio.streams.length > 0
    readonly property bool watching: users > 0 && sounding && Ryoku.AudioBars.analysing

    // the feed is back: every Bars says again whether it needs it
    signal resumed()

    onWatchingChanged: root.flatSeconds = 0

    function flat() {
        const levels = Ryoku.AudioBars.levels;
        for (let i = 0; i < levels.length; ++i)
            if (levels[i] > 0.001)
                return false;
        return true;
    }

    function restart(why) {
        if (resume.running)
            return;
        console.warn("nami: reabriendo la captura de audio (" + why + ")");
        root.flatSeconds = 0;
        root.held = Ryoku.AudioBars.activeOwners;
        Ryoku.AudioBars.activeOwners = [];
        resume.start();
    }

    Timer {
        interval: 1000
        repeat: true
        running: root.watching && !resume.running
        onTriggered: {
            if (!root.flat()) {
                root.flatSeconds = 0;
                root.tries = 0;
                return;
            }
            if (root.tries >= root.waits.length)
                return;
            root.flatSeconds += 1;
            if (root.flatSeconds >= root.waits[root.tries]) {
                root.tries += 1;
                root.restart("barras en cero con música, intento " + root.tries);
            }
        }
    }

    Timer {
        id: resume
        interval: 500
        onTriggered: {
            const held = root.held;
            root.held = [];
            for (const owner of held)
                if (owner)
                    Ryoku.AudioBars.setActive(owner, true);
            root.resumed();
        }
    }

    // asked from outside: Main opens or closes that panel
    signal panelAsked(string key)

    // ryoku-shell ipc call nami panel music
    // ryoku-shell ipc call nami reopenAudio
    IpcHandler {
        target: "nami"
        // music, calendar, ai, sys, quick, bt or notifs; again to close it
        function panel(key: string): void { root.panelAsked(key); }
        function reopenAudio(): void { root.restart("a mano"); }
        // what the watch sees, for when the bars look dead
        function audioState(): string {
            return JSON.stringify({ users: root.users, playing: Ryoku.Media.playing, sounding: root.sounding, active: Ryoku.AudioBars.active,
                analysing: Ryoku.AudioBars.analysing, silent: Ryoku.AudioBars.silent, energy: Ryoku.AudioBars.energy,
                peak: Math.max(0, ...Ryoku.AudioBars.levels), flatSeconds: root.flatSeconds, tries: root.tries });
        }
    }
}
