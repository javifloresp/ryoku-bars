import QtQuick
import Quickshell
import shell.services as Ryoku
import Lithic

// The launcher: what you type at the foot, and over it the results. A small bar
// comes up out of the lower edge and grows into the window. A result that is
// still there after a letter travels to its new place; the others fade where
// they are. The rows are always the same few, whatever there is to list.
FocusScope {
    id: root
    // Ryoku's search, lent by the launcher
    property var engine: null
    property bool open: false
    readonly property bool showing: up.value > 0
    readonly property alias moving: beat.running
    // done here
    signal dismissed()
    // closes, and does this once it is gone
    signal leave(var then)
    visible: showing || open

    readonly property real wide: 600
    readonly property real pad: 16
    readonly property real rowTall: 50
    readonly property int most: 7

    // «>» lists what the desktop can do
    readonly property bool asking: input.text.startsWith(">")
    readonly property string wanted: input.text.slice(1).trim().toLowerCase()
    property int at: 0
    onWantedChanged: at = 0
    readonly property var orders: [
        { title: "Fondo", note: "Cambia el fondo de pantalla", sign: "wallpaper", go: () => Ryoku.ShellState.requestSurface("wallpaper-picker", "") },
        { title: "Fondo al azar", note: "Pone otro de tus fondos", sign: "casino", go: () => Quickshell.execDetached(["ryogami", "wallpaper", "random"]) },
        { title: "Captura", note: "Toma una foto de la pantalla", sign: "photo_camera", go: () => Ryoku.ShellState.requestSurface("screenshot", "") },
        { title: "No molestar", note: "Prende o apaga los avisos", sign: "notifications_off", go: () => Ryoku.Toggles.toggleDnd() },
        { title: "Luz nocturna", note: "Hace más cálida la pantalla", sign: "nightlight", go: () => Ryoku.Toggles.toggleNight() },
        { title: "Atajos", note: "Todas las teclas del escritorio", sign: "keyboard", go: () => Ryoku.ShellState.requestSurface("cheatsheet", "") },
        { title: "Ajustes", note: "Abre Ryoku Settings", sign: "settings", go: () => Ryoku.ShellState.requestSurface("settings", "") },
        { title: "Bloquear", note: "Pide tu contraseña al volver", sign: "lock", go: () => Ryoku.SessionActions.run("lock") },
        { title: "Suspender", note: "Duerme la computadora", sign: "bedtime", go: () => Ryoku.SessionActions.run("suspend") }
    ]
    readonly property var rows: asking ? orders.filter(o => (o.title + " " + o.note).toLowerCase().includes(wanted)).map(o => ({ providerId: "order", resultKey: "order:" + o.title, title: o.title, note: o.note, sign: o.sign, go: o.go })) : engine ? engine.rows : []
    readonly property int chosen: asking ? Math.min(at, rows.length - 1) : engine ? engine.selectedIndex : -1
    readonly property var row: engine ? engine.selectedRow : null
    readonly property bool none: rows.length === 0 && (asking || engine !== null && !engine.busy)
    property string flash: ""
    // the keyboard is on what the chosen one can do
    property bool acting: false
    property int action: 0

    readonly property var modeNames: ({ apps: "Apps", windows: "Ventanas", files: "Archivos", actions: "Acciones" })
    readonly property var kinds: ({ apps: "App", windows: "Ventana", calc: "Cálculo", web: "Internet", find: "Archivo", recent: "Reciente", actions: "Acción", mpris: "Música" })
    readonly property var signs: ({ calc: "calculate", web: "language", find: "draft", recent: "history", actions: "bolt", mpris: "music_note", windows: "select_window" })
    readonly property var categories: [["WebBrowser", "Navegador"], ["TerminalEmulator", "Terminal"], ["FileManager", "Archivos"], ["Game", "Juegos"], ["InstantMessaging", "Mensajes"], ["Chat", "Mensajes"],
        ["AudioVideo", "Multimedia"], ["Audio", "Multimedia"], ["Graphics", "Gráficos"], ["Office", "Oficina"], ["Development", "Desarrollo"], ["Settings", "Ajustes"], ["System", "Sistema"], ["Network", "Red"], ["Utility", "Utilidad"]]
    function kindOf(r, entry) {
        if (r.providerId !== "apps")
            return kinds[r.providerId] || "";
        const of = entry ? Array.from(entry.categories || []) : [];
        const known = categories.find(c => of.includes(c[0]));
        return known ? known[1] : "App";
    }

    // what the chosen row can do: its own actions, its open windows, and closing them by force
    readonly property var acts: {
        const r = row, e = engine;
        if (asking || !r || !e || !r.primaryAction)
            return [];
        const names = { Launch: "Abrir", Open: "Abrir", Focus: "Ir a la ventana", Copy: "Copiar", Search: "Buscar", Run: "Ejecutar", Reveal: "Ver en su carpeta", "Show in folder": "Ver en su carpeta",
            "New Window": "Ventana nueva", "New Incognito Window": "Incógnito", "New Private Window": "Ventana privada", "New Tab": "Pestaña nueva" };
        const out = [r.primaryAction].concat(Array.isArray(r.secondaryActions) ? r.secondaryActions : [])
            .map(a => ({ text: names[a.name] || String(a.name || ""), go: () => e.run(r, a) }));
        const windows = e.windowsFor(r) || [];
        if (r.providerId === "apps")
            windows.forEach(w => out.push({ text: "Ir a " + (w.title || "su ventana"), go: () => w.focus() }));
        windows.forEach(w => out.push({ text: e.armedKill === String(w.id) ? "Presiona otra vez para cerrarla" : windows.length > 1 ? "Cerrar a la fuerza " + w.title : "Cerrar a la fuerza", danger: true, go: () => e.requestKill(String(w.id)) }));
        return out.slice(0, 8);
    }
    onActsChanged: action = Math.max(0, Math.min(action, acts.length - 1))

    function use(index) {
        if (asking) {
            if (rows[index])
                leave(rows[index].go);
            return;
        }
        engine.pick(index);
        engine.run(engine.selectedRow, null);
    }
    function enter() {
        if (asking)
            use(chosen);
        else if (!engine.current())
            return;
        else if (acting && acts[action])
            acts[action].go();
        else if (engine.selectedRow)
            engine.run(engine.selectedRow, null);
        else if (engine.mode === "apps" && engine.query.trim() !== "")
            engine.searchWeb();
    }
    function step(by) {
        if (asking)
            at = Math.max(0, Math.min(rows.length - 1, chosen + by));
        else
            engine.move(by);
    }
    function press(event) {
        const e = engine, ctrl = event.modifiers & Qt.ControlModifier, alt = event.modifiers & Qt.AltModifier;
        // on its way out it hears nothing more
        event.accepted = true;
        if (!e || !open)
            return;
        const move = event.key === Qt.Key_Down || ctrl && (event.key === Qt.Key_J || event.key === Qt.Key_N) ? 1
            : event.key === Qt.Key_Up || ctrl && (event.key === Qt.Key_K || event.key === Qt.Key_P) ? -1
            : event.key === Qt.Key_PageDown ? 5 : event.key === Qt.Key_PageUp ? -5 : 0;
        const side = acting ? event.key === Qt.Key_Right ? 1 : event.key === Qt.Key_Left ? -1 : 0 : 0;
        if (side !== 0)
            action = Math.max(0, Math.min(acts.length - 1, action + side));
        else if (move !== 0)
            step(move);
        else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter)
            enter();
        else if (event.key === Qt.Key_Tab && !ctrl) {
            acting = !acting && acts.length > 0;
            action = 0;
        } else if (event.key === Qt.Key_Backtab)
            acting = false;
        else if (event.key === Qt.Key_Escape) {
            if (acting)
                acting = false;
            else if (input.text !== "")
                input.text = "";
            else
                dismissed();
        } else if (alt && event.key >= Qt.Key_1 && event.key <= Qt.Key_9)
            asking ? use(event.key - Qt.Key_1) : e.runIndex(event.key - Qt.Key_0);
        else if (ctrl && event.key >= Qt.Key_1 && event.key < Qt.Key_1 + e.modes.length)
            e.setMode(e.modes[event.key - Qt.Key_1]);
        else if (event.key === Qt.Key_Right && e.ghost !== "" && input.cursorPosition === input.length)
            e.acceptGhost();
        else
            event.accepted = false;
    }
    Connections {
        target: root.engine
        function onQueryChanged() {
            if (!root.asking && input.text !== root.engine.query)
                input.text = root.engine.query;
        }
        function onSelectedKeyChanged() { root.acting = false; }
        function onFlashed(text) { root.flash = ({ "Copied": "Copiado", "Press again to kill it": "Presiona otra vez para cerrarla", "Killed": "Cerrada" })[text] || text; wipe.restart(); }
    }
    Timer { id: wipe; interval: 2500; onTriggered: root.flash = "" }

    // --- how it moves ---------------------------------------------------------

    // how far up it is, and the size of the frame
    EnSpring { id: up; grain: 0.002 }
    EnSpring { id: bw; value: 220; to: 220 }
    EnSpring { id: bh; value: 46; to: 46 }
    // the first of the rows in sight, and the light on the chosen one, in pixels
    EnSpring { id: roll }
    EnSpring { id: mark }
    EnSpring { id: glow; grain: 0.004 }
    readonly property bool bouncy: Prefs.s.bounce
    readonly property real listTall: rowTall * Math.max(1, Math.min(most, rows.length))
    readonly property real fullTall: pad + listTall + 10 + 28 + 10 + 46 + pad
    readonly property var pieces: [ask, deeds, empty]
    readonly property var slots: Array.from({ length: pool.count }, (_, i) => pool.itemAt(i)).filter(s => s)
    // for the test
    readonly property var edges: [up, bw, bh, roll, mark]
    readonly property alias box: box
    readonly property alias input: input
    property var laid: null

    onRowsChanged: if (open) Qt.callLater(lay)
    onChosenChanged: if (open) Qt.callLater(lay)
    onNoneChanged: if (open) Qt.callLater(lay)
    onOpenChanged: {
        if (open) {
            input.text = engine ? engine.query : "";
            acting = false;
            flash = "";
            input.forceActiveFocus();
            const s = bouncy ? 0.84 : 1;
            up.send(1, 0, 0.36, 1);
            bw.send(wide, 0.02, 0.36, s);
            ask.spring.send(1, 0.08, 0.4, bouncy ? 0.8 : 1);
            deeds.spring.send(1, 0.13, 0.4, bouncy ? 0.8 : 1);
            lay(true);
        } else {
            // out the other way round and much faster: from the top down
            slots.forEach(s => { if (s.show.to !== 0 || !s.show.still) s.show.send(0, Math.max(0, s.nth - roll.to / rowTall) * 0.004, 0.1, 1); });
            pieces.forEach((p, i) => p.spring.send(0, 0.01 + (2 - i) * 0.004, 0.1, 1));
            glow.send(0, 0, 0.1, 1);
            // Ryoku hands the focus to a window a quarter of a second from here, and
            // the surface has to be gone by then, at any speed
            const q = 1 / Math.max(1, Prefs.k);
            up.send(0, 0.02 * q, 0.2 * q, 1);
            bw.send(220, 0, 0.24 * q, 1);
            bh.send(46, 0, 0.24 * q, 1);
            beat.start();
        }
    }

    // Gives each result in sight one of the rows. Whoever was already there keeps
    // its own and goes to its new place.
    function lay(coming) {
        if (!open)
            return;
        const n = rows.length, fresh = laid !== rows || coming === true;
        let first = roll.to / rowTall;
        first = Math.max(0, Math.min(Math.max(0, n - most), chosen < first ? Math.max(0, chosen) : chosen > first + most - 1 ? chosen - most + 1 : first));
        const to = first * rowTall;
        if (fresh) {
            // another list: it starts where it belongs, and what was in sight does not jump
            const by = to - roll.value;
            slots.forEach(s => { s.place.value += by; s.place.to += by; });
            mark.value += by;
            roll.to = to;
            roll.snap();
        } else {
            // never more rows on the way than there are
            roll.value = Math.max(to - 8 * rowTall, Math.min(to + 8 * rowTall, roll.value));
            roll.send(to, 0, 0.26, 1);
        }
        laid = rows;
        const low = Math.max(0, Math.floor(Math.min(roll.value, to) / rowTall)), high = Math.min(n, Math.ceil(Math.max(roll.value, to) / rowTall) + most);
        const want = {};
        for (let i = low; i < high; i++) {
            const key = "$" + String(rows[i].resultKey || rows[i].id || i);
            want[want[key] === undefined ? key : key + "#" + i] = i;
        }
        for (const s of slots) {
            const i = s.key !== "" ? want[s.key] : undefined;
            if (i === undefined) {
                if (s.key !== "" && s.show.to !== 0)
                    s.show.send(0, 0, 0.11, 1);
                continue;
            }
            delete want[s.key];
            s.row = rows[i];
            s.nth = i;
            if (s.place.to !== i * rowTall)
                s.place.send(i * rowTall, 0, 0.3, 1);
            if (s.show.to !== 1)
                s.show.send(1, 0, 0.2, 1);
        }
        for (const key in want) {
            const i = want[key];
            // a free one, or the faintest of those that leave
            const s = slots.filter(s => s.show.to === 0).reduce((a, b) => a === null || b.show.value < a.show.value ? b : a, null);
            if (s === null)
                break;
            s.key = key;
            s.row = rows[i];
            s.nth = i;
            s.place.to = i * rowTall;
            s.place.snap();
            s.show.to = 0;
            s.show.snap();
            // when it opens, from what you type upwards; then, almost at once
            s.show.send(1, coming === true ? 0.12 + (Math.min(most, n) - 1 - (i - first)) * 0.032 : 0.02 + Math.max(0, i - first) * 0.006, coming === true ? 0.4 : 0.22, coming === true && bouncy ? 0.8 : 1);
        }
        if (chosen >= 0) {
            if (coming === true) {
                mark.to = chosen * rowTall;
                mark.snap();
            } else if (mark.to !== chosen * rowTall) {
                mark.send(chosen * rowTall, 0, 0.2, 1);
            }
        }
        // the light comes with the row it is on
        if (glow.to !== (chosen >= 0 ? 1 : 0))
            glow.send(chosen >= 0 ? 1 : 0, coming === true ? 0.12 + (Math.min(most, n) - 1 - (chosen - first)) * 0.032 : 0, coming === true ? 0.4 : 0.14, 1);
        if (empty.spring.to !== (none ? 1 : 0))
            empty.spring.send(none ? 1 : 0, none ? 0.05 : 0, none ? 0.3 : 0.11, 1);
        if (bh.to !== fullTall)
            bh.send(fullTall, 0, coming === true ? 0.44 : 0.3, coming === true && bouncy ? 0.84 : 1);
        beat.start();
    }

    EnBeat {
        id: beat
        springs: root.edges.concat([glow], root.pieces.map(p => p.spring), root.slots.map(s => s.place), root.slots.map(s => s.show))
        onStepped: {
            // less than a pixel left to see: that is all
            if (!root.open && up.value < 0.016)
                springs.forEach(s => { s.wait = 0; s.snap(); });
            root.slots.forEach(s => { if (s.key !== "" && s.show.to === 0 && s.show.still) { s.key = ""; s.row = null; } });
        }
    }

    // --- what is seen ---------------------------------------------------------

    MouseArea { anchors.fill: parent; enabled: root.open; acceptedButtons: Qt.AllButtons; onPressed: root.dismissed() }
    Rectangle {
        id: box
        objectName: "lanzador"
        x: (root.width - width) / 2
        // closed, it is right under the edge
        y: root.height - (height + 14) * up.value
        width: bw.value
        height: Math.max(1, bh.value)
        radius: Math.min(24, height / 2)
        color: EnInk.ground
        clip: true
        MouseArea { anchors.fill: parent; acceptedButtons: Qt.AllButtons }
        WheelHandler { property real turned: 0; onWheel: event => { turned += event.angleDelta.y; const by = Math.trunc(turned / 120); if (by !== 0) { turned -= by * 120; if (root.open) root.step(-by); } } }

        // held by its foot: the frame uncovers it as it grows
        Item {
            id: inside
            x: (box.width - width) / 2
            width: root.wide - 2 * root.pad
            height: box.height
            Item {
                id: list
                y: root.pad
                width: parent.width
                height: Math.max(0, inside.height - root.fullTall + root.listTall)
                clip: true
                Rectangle {
                    y: mark.value - roll.value
                    width: parent.width
                    height: root.rowTall - 4
                    radius: 12
                    color: root.acting ? EnInk.tint : EnInk.sel
                    visible: glow.value > 0.004
                    opacity: Math.max(0, Math.min(1, glow.value))
                }
                Repeater {
                    id: pool
                    model: 24
                    EnHit {
                        id: hit
                        readonly property int windows: root.engine && row && row.providerId === "apps" ? root.engine.windowsFor(row).length : 0
                        width: list.width
                        y: place.value - roll.value
                        // the one that leaves is under the one that comes
                        z: show.to
                        lit: !root.acting && show.to === 1 && Math.abs(mark.value - place.value) < root.rowTall / 2
                        entry: root.engine && row && row.providerId === "apps" ? root.engine.appEntry(row) : null
                        sign: row ? row.sign || root.signs[row.providerId] || "apps" : "apps"
                        kind: !row ? "" : windows > 0 ? windows + (windows > 1 ? " ventanas" : " ventana") : root.kindOf(row, entry)
                        onChosen: root.use(nth)
                    }
                }
            }
            Piece {
                id: empty
                y: root.pad
                width: parent.width
                height: root.rowTall
                rise: 8
                EnText { anchors.fill: parent; horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter; quiet: true; text: root.asking ? "No conozco ese comando" : root.engine && root.engine.mode === "apps" ? "Ninguna app se llama así. Enter lo busca en internet." : "No encontré nada con ese nombre." }
            }

            // what the chosen one can do; Tab comes down here
            Piece {
                id: deeds
                y: inside.height - root.pad - 46 - 10 - 28
                width: parent.width
                height: 28
                FontMetrics { id: small; font.family: EnInk.sans; font.pixelSize: 12 }
                function need(text) { return Math.min(220, Math.ceil(small.advanceWidth(text)) + 24); }
                // the widest one can be so that they all fit: only the long ones give way
                readonly property real widest: {
                    const wide = root.acts.map(a => need(a.text)).sort((a, b) => a - b);
                    let left = width - 6 * (wide.length - 1);
                    for (let i = 0; i < wide.length; i++) {
                        const share = left / (wide.length - i);
                        if (wide[i] > share)
                            return Math.floor(share);
                        left -= wide[i];
                    }
                    return 220;
                }
                Row {
                    spacing: 6
                    Repeater {
                        model: 8
                        Rectangle {
                            id: deed
                            required property int index
                            readonly property var act: root.acts[index] || null
                            readonly property bool on: root.acting && root.action === index
                            visible: act !== null
                            width: act ? Math.min(deeds.widest, deeds.need(act.text)) : 0
                            height: 28
                            radius: 10
                            color: on ? EnInk.sel : over.hovered ? EnInk.lift : EnInk.field
                            EnText { x: 12; width: parent.width - 23; anchors.verticalCenter: parent.verticalCenter; font.pixelSize: 12; color: deed.on ? EnInk.inkOnSel : deed.act && deed.act.danger ? EnInk.amber : EnInk.fg2; text: deed.act ? deed.act.text : "" }
                            HoverHandler { id: over; cursorShape: Qt.PointingHandCursor }
                            TapHandler { gesturePolicy: TapHandler.ReleaseWithinBounds; onTapped: if (root.open) deed.act.go() }
                        }
                    }
                }
                EnTag { visible: root.asking && root.rows.length > 0; x: 12; anchors.verticalCenter: parent.verticalCenter; text: "Enter lo hace" }
            }

            // the line you write on
            Piece {
                id: ask
                y: inside.height - root.pad - 46
                width: parent.width
                height: 46
                Rectangle { anchors.fill: parent; radius: 12; color: EnInk.field }
                Glyph { x: 14; anchors.verticalCenter: parent.verticalCenter; name: root.asking ? "chevron_right" : "search"; size: 20; ink: EnInk.sel }
                EnText { visible: input.text === "" && input.preeditText === ""; x: 49; anchors.verticalCenter: parent.verticalCenter; quiet: true; font.pixelSize: 15; text: "Busca, o escribe > para los comandos" }
                EnText { visible: !root.asking && text !== ""; x: 46 + input.contentWidth; anchors.verticalCenter: parent.verticalCenter; opacity: 0.45; font.pixelSize: 15; font.weight: Font.DemiBold; text: root.engine ? root.engine.ghost : "" }
                TextInput {
                    id: input
                    objectName: "busca"
                    x: 46
                    width: parent.width - 60 - told.width
                    anchors.verticalCenter: parent.verticalCenter
                    focus: true
                    clip: true
                    color: EnInk.fg
                    selectionColor: EnInk.sel
                    selectedTextColor: EnInk.inkOnSel
                    selectByMouse: true
                    font.family: EnInk.sans
                    font.pixelSize: 15
                    font.weight: Font.DemiBold
                    // read from the text itself: «asking» may still say what it was before
                    onTextChanged: if (root.engine && root.open && !text.startsWith(">") && root.engine.query !== text) root.engine.query = text
                    Keys.onPressed: event => root.press(event)
                    cursorDelegate: Rectangle { width: 2; radius: 1; color: EnInk.sel; visible: input.cursorVisible }
                }
                EnTag {
                    id: told
                    anchors.right: parent.right
                    anchors.rightMargin: 14
                    anchors.verticalCenter: parent.verticalCenter
                    font.features: { "tnum": 1 }
                    readonly property string where: !root.asking && root.engine ? root.modeNames[root.engine.mode] || "" : ""
                    text: root.flash !== "" ? root.flash : [where, root.rows.length > root.most ? root.chosen + 1 + " de " + root.rows.length : ""].filter(t => t !== "").join(" · ")
                }
            }
        }
    }
}
