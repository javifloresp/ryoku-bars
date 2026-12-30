pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// The programs that hold the most memory, all their processes together. It is
// read only while something shows it.
Singleton {
    id: root
    property int users: 0
    // [{ name, bytes }], the largest first
    property var apps: []
    Process {
        id: proc
        // what is theirs alone: memory shared between processes is left out
        command: ["sh", "-c", "for p in /proc/[0-9]*; do read -r a r s z < $p/statm && read -r c < $p/comm && echo $(((r - s) * 4)) $c; done 2>/dev/null"]
        stdout: StdioCollector {
            onStreamFinished: {
                const sum = ({});
                for (const line of text.split("\n")) {
                    const m = line.match(/^\s*(\d+)\s+(.+)$/);
                    if (m)
                        sum[m[2]] = (sum[m[2]] || 0) + Number(m[1]) * 1024;
                }
                root.apps = Object.keys(sum).map(name => ({ name: name, bytes: sum[name] })).sort((a, b) => b.bytes - a.bytes).slice(0, 5);
            }
        }
    }
    Timer { interval: 4000; repeat: true; triggeredOnStart: true; running: root.users > 0; onTriggered: if (!proc.running) proc.running = true }
}
