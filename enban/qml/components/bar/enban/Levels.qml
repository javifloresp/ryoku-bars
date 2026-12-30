pragma Singleton
import QtQuick
import Quickshell
import shell.services as Ryoku

// The volume, the microphone and the brightness, for a moment after they change.
Singleton {
    id: root
    // the bar says it draws them, and no other style was chosen for them
    readonly property bool mine: Ryoku.Shells.owns("osd") && Ryoku.Shells.selected("osd") === null
    property bool shown: false
    property string kind: "volume"
    // one more with each change
    property int times: 0
    readonly property real most: kind === "volume" && value > 1.005 ? 1.5 : 1
    readonly property real value: kind === "brightness" ? Ryoku.OsdFeed.brightness : kind === "mic" ? Ryoku.OsdFeed.micVolume : Ryoku.OsdFeed.volume
    readonly property bool off: kind !== "brightness" && ((kind === "mic" ? Ryoku.OsdFeed.micMuted : Ryoku.OsdFeed.muted) || Math.round(value * 100) === 0)
    readonly property string icon: kind === "brightness" ? "light_mode" : kind === "mic" ? (off ? "mic_off" : "mic") : off ? "volume_off" : value > 0.5 ? "volume_up" : "volume_down"
    readonly property string name: kind === "brightness" ? "Brillo" : kind === "mic" ? "Micrófono" : "Volumen"

    // the first values come as the shell starts; nobody changed anything
    property bool armed: false
    Timer { interval: 2000; running: true; onTriggered: root.armed = true }
    Timer { id: hold; interval: 1500; onTriggered: root.shown = false }
    function flash(kind) {
        if (!root.armed || !root.mine)
            return;
        root.kind = kind;
        root.times++;
        root.shown = true;
        hold.restart();
    }
    Connections {
        target: Ryoku.OsdFeed
        function onVolumeChanged() { root.flash("volume"); }
        function onMutedChanged() { root.flash("volume"); }
        // the microphone moves on its own in a call; only a change you asked for shows
        function onMicVolumeChanged() { if (Ryoku.OsdFeed.acceptsMicVolume(Ryoku.OsdFeed.micVolume)) root.flash("mic"); }
        function onMicMutedChanged() { root.flash("mic"); }
        function onBrightnessSeqChanged() { root.flash("brightness"); }
    }
}
