pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Asked from outside: ryoku-shell ipc call enban panel music
Singleton {
    id: root
    signal panelAsked(string key)
    IpcHandler {
        target: "enban"
        // music, day, system, claude, tsuba, net, notices, walls or power; again to close it
        function panel(key: string): void { root.panelAsked(key); }
    }
}
