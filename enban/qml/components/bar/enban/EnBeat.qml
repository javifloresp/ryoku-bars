import QtQuick

// A clock for what moves with the window already still. Whoever sends a spring
// starts it, and it stops on its own when nothing is left to move.
FrameAnimation {
    id: root
    property var springs: []
    // something besides the springs still moves; it steps along with them
    property bool busy: false
    signal stepped(real dt)
    // the usual frame plus a part of what is owed, as the stage does
    property real pace: 1 / 60
    property real owed: 0
    property bool fresh: true
    onRunningChanged: { fresh = true; owed = 0; }
    onTriggered: {
        const took = fresh ? pace : Math.max(0.002, Math.min(1 / 30, frameTime));
        fresh = false;
        pace += (took - pace) * 0.08;
        owed += took;
        const part = pace + (owed - pace) * 0.2;
        owed -= part;
        const dt = Prefs.calm ? 10 : part / Prefs.k;
        stepped(dt);
        let still = !busy;
        for (const s of springs) {
            s.step(dt);
            if (Prefs.calm) { s.wait = 0; s.snap(); }
            still = still && s.still;
        }
        if (still)
            stop();
    }
}
