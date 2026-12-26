pragma Singleton
import QtQuick
import Quickshell
import shell.services as Ryoku

// What the notices share. Ryoku keeps the list and would take each one away on
// its own clock; while Emaki draws them, the fire is the clock.
Singleton {
    id: root
    // how many cards are on screen; nothing is touched when there is none
    property int users: 0
    // the notice under the pointer, on whichever screen
    property int held: -1
    readonly property int most: 3
    signal renewed(int id)
    signal pushed(int id)

    function waits(n) { return n !== null && n !== undefined && Number(n.urgency) === 2; }
    // how long it burns; 0 stays until you answer
    function life(n) {
        const asked = Number(n.expireTimeout);
        return root.waits(n) || asked === 0 ? 0 : asked > 0 ? Math.min(6000, asked) : 6000;
    }

    function tidy() {
        if (root.users < 1)
            return;
        const all = Ryoku.Notifs.popups;
        for (const n of all)
            if (Ryoku.Notifs.popupExpireAt[n.id] !== undefined) {
                Ryoku.Notifs.cancelPopupTimeout(n.id);
                root.renewed(n.id);
            }
        // who waits for you stays on top
        const rest = all.filter(n => !root.waits(n)), sorted = [...all.filter(root.waits), ...rest];
        if (sorted.some((n, i) => n !== all[i]))
            Ryoku.Notifs.popups = sorted;
        for (const n of rest.slice(root.most))
            root.pushed(n.id);
    }
    onUsersChanged: Qt.callLater(root.tidy)
    Connections {
        target: Ryoku.Notifs
        function onPopupsChanged() { Qt.callLater(root.tidy); }
    }

    // burnt: out of the screen. A passing one ends here, the rest stay in 報
    function burnt(n) {
        if (!n || !Ryoku.Notifs.popups.includes(n))
            return;
        if (n.transient && typeof n.expire === "function")
            n.expire();
        else
            Ryoku.Notifs.removePopup(n);
    }

    readonly property var signs: [
        [/tsuba/, "鍔"], [/mail|correo|thunderbird|geary|outlook/, "文"],
        [/slack|discord|telegram|whatsapp|signal|teams|messages|mensajes|element/, "話"],
        [/download|descarga/, "落"], [/calendar|agenda/, "暦"], [/spotify|music|música|tidal|mpv|vlc/, "曲"],
        [/screenshot|captura|grim|hyprshot|satty/, "画"], [/battery|batería|power|upower/, "電"],
        [/bluetooth|blueman/, "歯"], [/network|wi-?fi|\bred\b/, "網"], [/update|actualiza|pacman/, "新"],
        [/disk|disco|udisk/, "蔵"], [/chrom|firefox|browser|brave|zen/, "網"], [/ryoku/, "力"]
    ]
    function sign(n) {
        const who = [n.appName, n.desktopEntry].join(" ").toLowerCase(), what = String(n.summary || "").toLowerCase();
        const row = root.signs.find(s => s[0].test(what) && s[1] === "落") || root.signs.find(s => s[0].test(who));
        return row ? row[1] : "報";
    }
}
