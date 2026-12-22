import QtQuick
import shell.services as Ryoku

// Live audio bars from Ryoku's shared cava feed (AudioBars). Each bar reads
// the loudest bin around its place in the spectrum; `mirror` makes them grow
// out from the centre, `hang` makes them drop from the top edge instead of
// growing from the middle. The feed only runs while some Bars is `running`, so
// a paused song or a hidden bar costs nothing; at rest the bars settle.
Item {
    id: root
    property int count: 5
    property bool mirror: false
    property bool hang: false
    property bool running: false
    property real barWidth: 3
    property real spacing: 2
    property real minHeight: 3
    property color color: Ryoku.Theme.primary
    // how much the levels are amplified before they are drawn
    property real gain: 1

    // response from Nami's settings: how fast bars follow, how much quiet
    // passages are lifted
    readonly property int followMs: Prefs.s.vizResponse === "soft" ? 170
        : Prefs.s.vizResponse === "lively" ? 45 : 90
    readonly property real lift: Prefs.s.vizResponse === "soft" ? 0.85
        : Prefs.s.vizResponse === "lively" ? 0.5 : 0.65

    implicitWidth: count * barWidth + (count - 1) * spacing
    implicitHeight: 14

    onRunningChanged: Ryoku.AudioBars.setActive(root, running)
    Component.onCompleted: Ryoku.AudioBars.setActive(root, running)
    Component.onDestruction: Ryoku.AudioBars.setActive(root, false)
    Connections {
        target: AudioWatch
        function onResumed() { Ryoku.AudioBars.setActive(root, root.running); }
    }

    // most of the energy in music lives in the lower bins; spread the bars
    // over the first 70 % of the feed so the far end is not always flat
    function level(i) {
        if (!root.running || Ryoku.AudioBars.silent)
            return 0;
        const src = Ryoku.AudioBars.levels;
        const n = src.length;
        if (n === 0 || root.count <= 0)
            return 0;
        const half = root.mirror ? Math.ceil(root.count / 2) : root.count;
        const centre = (root.count - 1) / 2;
        const pos = root.mirror ? Math.abs(i - centre) / Math.max(1, centre) : i / Math.max(1, root.count - 1);
        const usable = n * 0.7;
        const first = Math.min(n - 1, Math.floor(pos * (usable - 1)));
        const span = Math.max(1, Math.floor(usable / half));
        let peak = 0;
        for (let j = 0; j < span; ++j)
            peak = Math.max(peak, Number(src[Math.min(n - 1, first + j)]) || 0);
        return Math.pow(Math.max(0, Math.min(1, peak * root.gain)), root.lift);
    }

    Row {
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.verticalCenter: root.hang ? undefined : parent.verticalCenter
        anchors.top: root.hang ? parent.top : undefined
        spacing: root.spacing
        Repeater {
            model: root.count
            Rectangle {
                required property int index
                anchors.verticalCenter: root.hang ? undefined : parent.verticalCenter
                anchors.top: root.hang ? parent.top : undefined
                width: root.barWidth
                radius: root.barWidth / 2
                color: root.color
                opacity: root.running ? 1 : 0.5
                height: Math.max(root.minHeight, root.height * root.level(index))
                Behavior on height {
                    NumberAnimation { duration: root.followMs; easing.type: Easing.OutQuad }
                }
                Behavior on opacity {
                    NumberAnimation { duration: Motion.effectsMs }
                }
            }
        }
    }
}
