pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Asked from outside: ryoku-shell ipc call awa panel music
Singleton {
    id: root
    signal panelAsked(string key)
    IpcHandler {
        target: "awa"
        // home, music, tsuba, claude, system, notices, net or center; again to close it
        function panel(key: string): void { root.panelAsked(key); }
    }
}
