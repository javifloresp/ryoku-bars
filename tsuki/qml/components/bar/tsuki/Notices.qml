pragma Singleton
import QtQuick
import Quickshell
import shell.services as Ryoku

// What the notices share. Ryoku keeps the list and would take each one away on
// its own clock; while Tsuki draws them, the ring of light is the clock.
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
    // how long it shines; 0 stays until you answer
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

    // swallowed: out of the screen. A passing one ends here, the rest stay in the bell
    function swallowed(n) {
        if (!n || !Ryoku.Notifs.popups.includes(n))
            return;
        if (n.transient && typeof n.expire === "function")
            n.expire();
        else
            Ryoku.Notifs.removePopup(n);
    }

    readonly property var signs: [
        [/tsuba/, "tsuba"], [/mail|correo|thunderbird|geary|outlook/, "mail"],
        [/slack|discord|telegram|whatsapp|signal|teams|messages|mensajes|element/, "chat"],
        [/download|descarga/, "download"], [/calendar|agenda/, "event"], [/spotify|music|música|tidal|mpv|vlc/, "music_note"],
        [/screenshot|captura|grim|hyprshot|satty/, "screenshot_monitor"], [/battery|batería|power|upower/, "battery_charging_full"],
        [/bluetooth|blueman/, "bluetooth"], [/network|wi-?fi|\bred\b/, "wifi"], [/update|actualiza|pacman/, "system_update_alt"],
        [/disk|disco|udisk/, "hard_drive"], [/chrom|firefox|browser|brave|zen/, "language"], [/ryoku/, "desktop_windows"]
    ]
    function sign(n) {
        const who = [n.appName, n.desktopEntry].join(" ").toLowerCase(), what = String(n.summary || "").toLowerCase();
        const row = root.signs.find(s => s[0].test(what) && s[1] === "download") || root.signs.find(s => s[0].test(who));
        return row ? row[1] : "notifications";
    }
}
