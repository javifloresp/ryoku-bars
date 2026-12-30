pragma Singleton
import QtQuick
import Quickshell
import shell.services as Ryoku

// The notices that have just arrived. Ryoku keeps the list and would take each
// one away on its own clock; while Enban shows them, this is their clock, and it
// stops with the pointer over any of them: if the others left, the one being read
// would move from under it.
Singleton {
    id: root
    // the bar says it draws them, and no other style was chosen for them
    readonly property bool mine: Ryoku.Shells.owns("notifications") && Ryoku.Shells.selected("notification") === null
    // how many screens show them; nothing is touched when there is none
    property int users: 0
    // the cards under a pointer
    property var hands: []
    readonly property bool held: hands.length > 0
    function hold(who, on) {
        const rest = hands.filter(h => h !== who);
        if (on || rest.length !== hands.length)
            hands = on ? rest.concat([who]) : rest;
    }
    readonly property int most: 3
    // what each one says, by its id
    property var said: ({})
    // how much of its time is gone, from 0 to 1
    property var spent: ({})

    function waits(n) { return n !== null && n !== undefined && Number(n.urgency) === 2; }
    // how long it shines; 0 stays until you answer
    function life(n) {
        const asked = Number(n.expireTimeout);
        return root.waits(n) || asked === 0 ? 0 : asked > 0 ? Math.min(6000, asked) : 6000;
    }
    function plain(s) {
        return String(s || "").replace(/<[^>]*>/g, "").replace(/&lt;/g, "<").replace(/&gt;/g, ">").replace(/&quot;/g, "\"").replace(/&#39;|&apos;/g, "'").replace(/&amp;/g, "&").trim();
    }
    function face(n) { return Ryoku.Notifs.imageUrl(n.image, false) || Ryoku.Notifs.imageUrl(n.appIcon, true) || String(Ryoku.Icons.appIcon(n.desktopEntry || n.appName || "") || ""); }
    function tell(n) {
        const acts = Array.from(n.actions || []), waits = root.waits(n);
        // who waits for you may ask with several answers
        const named = acts.filter(a => a.identifier !== "default").slice(0, waits ? 6 : 2);
        return {
            id: n.id, app: n.appName || "Aviso", title: root.plain(n.summary), body: root.plain(n.body), waits: waits, life: root.life(n),
            sign: root.sign(n), face: root.face(n), since: Date.now(),
            opens: acts.some(a => a.identifier === "default"),
            buttons: named.length > 0 ? named.map(a => ({ key: a.identifier, text: String(a.text || a.identifier) }))
                : acts.length > 0 ? [{ key: "default", text: waits ? "Ir" : "Abrir" }] : []
        };
    }
    function hear(n) {
        const next = Object.assign({}, root.said);
        const was = next[n.id];
        next[n.id] = root.tell(n);
        if (was)
            next[n.id].since = was.since;
        root.said = next;
    }

    function tidy() {
        if (root.users < 1 || !root.mine)
            return;
        const all = Array.from(Ryoku.Notifs.popups), said = ({}), spent = ({});
        for (const n of all) {
            const fresh = Ryoku.Notifs.popupExpireAt[n.id] !== undefined || root.said[n.id] === undefined;
            said[n.id] = fresh ? root.tell(n) : root.said[n.id];
            spent[n.id] = fresh ? 0 : root.spent[n.id] || 0;
            if (Ryoku.Notifs.popupExpireAt[n.id] !== undefined)
                Ryoku.Notifs.cancelPopupTimeout(n.id);
        }
        root.said = said;
        root.spent = spent;
        // who waits for you stays on top, and of the rest only the newest stay
        const rest = all.filter(n => !root.waits(n)), sorted = [...all.filter(root.waits), ...rest];
        if (sorted.some((n, i) => n !== all[i]))
            Ryoku.Notifs.popups = sorted;
        for (const n of rest.slice(root.most))
            root.shut(n);
    }
    onUsersChanged: Qt.callLater(root.tidy)
    onMineChanged: Qt.callLater(root.tidy)
    Connections {
        target: Ryoku.Notifs
        function onPopupsChanged() { Qt.callLater(root.tidy); }
    }
    // a sender can change what it said
    Instantiator {
        model: root.users > 0 && root.mine ? Ryoku.Notifs.popups : []
        delegate: Connections {
            required property var modelData
            target: modelData && typeof modelData.objectName === "string" ? modelData : null
            ignoreUnknownSignals: true
            function onSummaryChanged() { root.hear(modelData); }
            function onBodyChanged() { root.hear(modelData); }
            function onActionsChanged() { root.hear(modelData); }
            // who starts to wait for you goes up to its place
            function onUrgencyChanged() { root.hear(modelData); Qt.callLater(root.tidy); }
        }
    }
    // a plain clock, so a notice ends even where nobody is drawing it
    Timer {
        readonly property int beat: 50
        interval: beat
        repeat: true
        running: root.users > 0 && root.mine && !root.held && Ryoku.Notifs.popups.some(n => n && root.said[n.id] && root.said[n.id].life > 0)
        onTriggered: {
            const next = Object.assign({}, root.spent), over = [];
            for (const n of Ryoku.Notifs.popups) {
                const life = root.said[n.id] ? root.said[n.id].life : 0;
                if (life <= 0)
                    continue;
                next[n.id] = Math.min(1, (next[n.id] || 0) + beat / life);
                if (next[n.id] >= 1)
                    over.push(n);
            }
            root.spent = next;
            over.forEach(root.shut);
        }
    }

    // out of the screen. A passing one ends here, the rest stay in the bell
    function shut(n) {
        if (!n || !Ryoku.Notifs.popups.includes(n))
            return;
        if (n.transient && typeof n.expire === "function")
            n.expire();
        else
            Ryoku.Notifs.removePopup(n);
    }
    // the answer to a notice; "" is to put it away
    function answer(id, key) {
        const n = Ryoku.Notifs.popups.find(p => p && p.id === id);
        if (!n)
            return;
        const act = key === "" ? null : Array.from(n.actions || []).find(a => a.identifier === key);
        const waits = root.waits(n);
        // before it is shut: a passing one, such as Tsuba's, is destroyed there and
        // its answer with it
        if (act)
            act.invoke();
        root.shut(n);
        if (key === "" && !waits)
            Ryoku.Notifs.dismiss(n);
    }

    readonly property var signs: [
        [/tsuba/, "terminal"], [/mail|correo|thunderbird|geary|outlook/, "mail"],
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
