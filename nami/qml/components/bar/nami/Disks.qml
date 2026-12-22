pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Each physical disk, read from lsblk every minute while something shows it:
// its model, size, how full its mounted filesystems are, and the partitions
// that are not mounted (with a way to mount them through udisks).
Singleton {
    id: root
    property int users: 0
    // [{ dev, model, tran, size, used, total, pct, mounted, mounts: [...], parts: [{ dev, label, fs, size, used, total, mount }], unmounted: [...] }]
    property var disks: []
    readonly property var mounted: disks.filter(d => d.mounted)
    readonly property var main: disks.find(d => d.mounts.indexOf("/") >= 0) || (mounted.length > 0 ? mounted[0] : null)

    function refresh() {
        if (!proc.running)
            proc.running = true;
    }
    function mount(dev) {
        Quickshell.execDetached(["udisksctl", "mount", "-b", dev]);
        later.restart();
    }
    function unmount(dev) {
        Quickshell.execDetached(["udisksctl", "unmount", "-b", dev]);
        later.restart();
    }
    function shortName(d) {
        const m = String(d.model || d.dev).trim().split(/\s+/);
        return m[0];
    }

    function walk(node, disk) {
        const mps = (node.mountpoints || []).filter(m => m && m !== "[SWAP]");
        if (node.fssize && mps.length > 0) {
            disk.used += Number(node.fsused) || 0;
            disk.total += Number(node.fssize) || 0;
            const shortest = mps.slice().sort((a, b) => a.length - b.length)[0];
            disk.mounts = disk.mounts.concat(mps);
            disk.parts.push({ dev: "/dev/" + node.name, label: node.label || "", fs: node.fstype || "",
                size: Number(node.size) || 0, used: Number(node.fsused) || 0, total: Number(node.fssize) || 0, mount: shortest });
        } else if (node.type === "part" && node.fstype && node.fstype !== "swap"
                   && node.fstype !== "crypto_LUKS" && !(node.children && node.children.length)) {
            disk.unmounted.push({ dev: "/dev/" + node.name, label: node.label || node.name,
                fs: node.fstype, size: Number(node.size) || 0 });
        }
        for (const c of (node.children || []))
            root.walk(c, disk);
    }

    Process {
        id: proc
        command: ["lsblk", "-J", "-b", "-o", "NAME,SIZE,TYPE,MODEL,TRAN,FSTYPE,MOUNTPOINTS,FSUSED,FSSIZE,LABEL"]
        stdout: StdioCollector {
            onStreamFinished: {
                let tree;
                try { tree = JSON.parse(text); } catch (e) { return; }
                const out = [];
                for (const n of (tree.blockdevices || [])) {
                    if (n.type !== "disk" || !(Number(n.size) > 0) || String(n.name).indexOf("zram") === 0)
                        continue;
                    const disk = { dev: "/dev/" + n.name, model: String(n.model || n.name).trim(), tran: n.tran || "",
                        size: Number(n.size), used: 0, total: 0, mounts: [], parts: [], unmounted: [] };
                    root.walk(n, disk);
                    disk.mounted = disk.total > 0;
                    disk.pct = disk.mounted ? disk.used / disk.total * 100 : 0;
                    if (disk.mounted || disk.unmounted.length > 0)
                        out.push(disk);
                }
                // the system disk first, then mounted ones, then the rest
                out.sort((a, b) => (b.mounts.indexOf("/") >= 0) - (a.mounts.indexOf("/") >= 0)
                    || (b.mounted ? 1 : 0) - (a.mounted ? 1 : 0) || b.size - a.size);
                root.disks = out;
            }
        }
    }

    Timer { id: later; interval: 2500; onTriggered: root.refresh() }

    Timer {
        interval: 60000
        running: root.users > 0
        repeat: true
        triggeredOnStart: true
        onTriggered: root.refresh()
    }
}
