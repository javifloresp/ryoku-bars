import QtQuick
import Quickshell
import shell.services as Ryoku
import Ryoku.Ui.Singletons
import Lithic

// The launcher's page: what you type, the results as rows, and what the chosen
// one can do at the foot. The search itself is Ryoku's engine.
FocusScope {
    id: root
    readonly property var engine: WkFind.engine
    // «>» lists what the desktop can do
    readonly property bool asking: input.text.startsWith(">")
    readonly property string wanted: input.text.slice(1).trim().toLowerCase()
    property int at: 0
    onWantedChanged: at = 0
    readonly property var orders: [
        { title: "Fondo", note: "Cambia el fondo de pantalla", sign: "wallpaper", go: () => Ryoku.ShellState.requestSurface("wallpaper-picker", "") },
        { title: "Fondo al azar", note: "Pone otro de tus fondos", sign: "casino", go: () => Quickshell.execDetached(["ryogami", "wallpaper", "random"]) },
        { title: "Slack", note: "Copia el tema de Slack con los colores de ahora", sign: "palette", go: () => WkCall.copySlack() },
        { title: "Captura", note: "Toma una foto de la pantalla", sign: "photo_camera", go: () => Ryoku.ShellState.requestSurface("screenshot", "") },
        { title: "No molestar", note: "Prende o apaga los avisos", sign: "notifications_off", go: () => Ryoku.Toggles.toggleDnd() },
        { title: "Luz nocturna", note: "Hace más cálida la pantalla", sign: "nightlight", go: () => Ryoku.Toggles.toggleNight() },
        { title: "Atajos", note: "Todas las teclas del escritorio", sign: "keyboard", go: () => Ryoku.ShellState.requestSurface("cheatsheet", "") },
        { title: "Ajustes", note: "Abre Ryoku Settings", sign: "settings", go: () => Ryoku.ShellState.requestSurface("settings", "") },
        { title: "Bloquear", note: "Pide tu contraseña al volver", sign: "lock", go: () => Ryoku.SessionActions.run("lock") },
        { title: "Suspender", note: "Duerme la computadora", sign: "bedtime", go: () => Ryoku.SessionActions.run("suspend") }
    ]
    readonly property var rows: asking ? orders.filter(o => (o.title + " " + o.note).toLowerCase().includes(wanted)).map(o => ({ providerId: "order", title: o.title, note: o.note, sign: o.sign, go: o.go })) : engine ? engine.rows : []
    readonly property int chosen: asking ? Math.min(at, rows.length - 1) : engine ? engine.selectedIndex : -1
    readonly property var row: engine ? engine.selectedRow : null
    readonly property real rowHeight: 50
    property string flash: ""
    // the keyboard is on the actions beside the list
    property bool acting: false
    property int action: 0
    implicitHeight: list.height + (deeds.visible ? 38 : 0) + 8 + ask.height

    readonly property var modeNames: ({ all: "Todo", apps: "Apps", windows: "Ventanas", files: "Archivos", actions: "Acciones" })
    readonly property var kinds: ({ apps: "App", windows: "Ventana", calc: "Cálculo", web: "Internet", find: "Archivo", recent: "Reciente", actions: "Acción", mpris: "Música" })
    readonly property var categories: [["WebBrowser", "Navegador"], ["TerminalEmulator", "Terminal"], ["FileManager", "Archivos"], ["Game", "Juegos"], ["InstantMessaging", "Mensajes"], ["Chat", "Mensajes"],
        ["AudioVideo", "Multimedia"], ["Audio", "Multimedia"], ["Graphics", "Gráficos"], ["Office", "Oficina"], ["Development", "Desarrollo"], ["Settings", "Ajustes"], ["System", "Sistema"], ["Network", "Red"], ["Utility", "Utilidad"]]
    function kindOf(r) {
        if (r.providerId !== "apps")
            return root.kinds[r.providerId] || "";
        const entry = root.engine.appEntry(r), of = entry ? Array.from(entry.categories || []) : [];
        const known = root.categories.find(c => of.includes(c[0]));
        return known ? known[1] : "App";
    }

    // what the chosen row can do: its own actions, its open windows, and closing them by force
    readonly property var acts: {
        const r = root.row, e = root.engine;
        if (root.asking || !r || !e || !r.primaryAction)
            return [];
        const names = { Launch: "Abrir", Open: "Abrir", Focus: "Ir a la ventana", Copy: "Copiar", Search: "Buscar", Run: "Ejecutar", Reveal: "Ver en su carpeta", "Show in folder": "Ver en su carpeta" };
        const out = [r.primaryAction].concat(Array.isArray(r.secondaryActions) ? r.secondaryActions : [])
            .map((a, i) => ({ text: names[a.name] || String(a.name || ""), hint: i === 0 ? "Enter" : "", go: () => e.run(r, a) }));
        const open = e.windowsFor(r) || [];
        if (r.providerId === "apps")
            open.forEach(w => out.push({ text: "Ir a " + (w.title || "su ventana"), hint: w.workspace ? "Escritorio " + w.workspace : "", go: () => w.focus() }));
        open.forEach(w => out.push({ text: e.armedKill === String(w.id) ? "Presiona otra vez para cerrarla" : open.length > 1 ? "Cerrar a la fuerza " + w.title : "Cerrar a la fuerza", hint: "", danger: true, go: () => e.requestKill(String(w.id)) }));
        return out.slice(0, 8);
    }
    onActsChanged: root.action = Math.max(0, Math.min(root.action, root.acts.length - 1))

    function start() {
        input.text = root.engine ? root.engine.query : "";
        root.acting = false;
        root.flash = "";
        input.forceActiveFocus();
    }
    function obey(order) {
        input.text = "";
        WkFind.dismissed();
        order.go();
    }
    function enter() {
        if (root.asking) {
            if (root.rows[root.chosen])
                root.obey(root.rows[root.chosen]);
            return;
        }
        if (!root.engine || !root.engine.current())
            return;
        if (root.acting && root.acts[root.action])
            root.acts[root.action].go();
        else if (root.row)
            root.engine.run(root.engine.selectedRow, null);
        else if (root.engine.mode === "apps" && root.engine.query.trim() !== "")
            root.engine.searchWeb();
    }
    function press(event) {
        const e = root.engine, ctrl = event.modifiers & Qt.ControlModifier, alt = event.modifiers & Qt.AltModifier;
        if (!e)
            return;
        const move = event.key === Qt.Key_Down || ctrl && (event.key === Qt.Key_J || event.key === Qt.Key_N) ? 1
            : event.key === Qt.Key_Up || ctrl && (event.key === Qt.Key_K || event.key === Qt.Key_P) ? -1
            : event.key === Qt.Key_PageDown ? 5 : event.key === Qt.Key_PageUp ? -5 : 0;
        event.accepted = true;
        if (move !== 0) {
            if (root.asking)
                root.at = Math.max(0, Math.min(root.rows.length - 1, root.chosen + move));
            else if (root.acting)
                root.action = Math.max(0, Math.min(root.acts.length - 1, root.action + Math.sign(move)));
            else
                e.move(move);
        } else if (root.acting && (event.key === Qt.Key_Right || event.key === Qt.Key_Left)) {
            root.action = Math.max(0, Math.min(root.acts.length - 1, root.action + (event.key === Qt.Key_Right ? 1 : -1)));
        } else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
            root.enter();
        } else if (event.key === Qt.Key_Tab && !ctrl) {
            root.acting = !root.acting && root.acts.length > 0;
            root.action = 0;
        } else if (event.key === Qt.Key_Backtab) {
            root.acting = false;
        } else if (event.key === Qt.Key_Escape) {
            if (root.acting)
                root.acting = false;
            else if (input.text !== "")
                input.text = "";
            else
                WkFind.dismissed();
        } else if (alt && event.key >= Qt.Key_1 && event.key <= Qt.Key_9) {
            e.runIndex(event.key - Qt.Key_0);
        } else if (ctrl && event.key >= Qt.Key_1 && event.key < Qt.Key_1 + e.modes.length) {
            e.setMode(e.modes[event.key - Qt.Key_1]);
        } else if (event.key === Qt.Key_Right && e.ghost !== "" && input.cursorPosition === input.length) {
            e.acceptGhost();
        } else {
            event.accepted = false;
        }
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


    ListView {
        id: list
        width: parent.width
        height: root.rowHeight * Math.max(1, Math.min(7, count))
        clip: true
        boundsBehavior: Flickable.StopAtBounds
        model: root.rows
        currentIndex: root.chosen
        onCurrentIndexChanged: if (currentIndex >= 0) positionViewAtIndex(currentIndex, ListView.Contain)
        delegate: Item {
            id: line
            required property var modelData
            required property int index
            readonly property bool on: root.chosen === index
            readonly property int opened: root.engine && modelData.providerId === "apps" ? root.engine.windowsFor(modelData).length : 0
            readonly property var entry: root.engine && modelData.providerId === "apps" ? root.engine.appEntry(modelData) : null
            width: list.width
            height: root.rowHeight
            Rectangle { width: parent.width; height: parent.height - 4; radius: 12; color: line.on ? WkInk.tint : overLine.hovered ? WkInk.field : WkInk.ground; opacity: line.on && root.acting ? 0.7 : 1 }
            Image { id: icon; x: 14; y: 9; width: 28; height: 28; source: String(line.modelData.icon || ""); sourceSize: Qt.size(56, 56); fillMode: Image.PreserveAspectFit; asynchronous: true }
            Glyph {
                anchors.centerIn: icon
                visible: icon.status !== Image.Ready
                size: 22
                ink: line.on ? WkInk.sel : WkInk.fg2
                name: line.modelData.sign || ({ calc: "calculate", web: "language", find: "draft", recent: "history", actions: "bolt", mpris: "music_note", windows: "select_window" })[line.modelData.providerId] || "apps"
            }
            Column {
                x: 56
                width: side.x - x - 12
                y: 23 - height / 2
                WkText { width: parent.width; font.pixelSize: 14; font.weight: line.on ? Font.DemiBold : Font.Normal; text: line.modelData.title || "" }
                WkTag { width: parent.width; visible: text !== ""; text: line.modelData.note || line.modelData.subtitle || (line.entry ? line.entry.comment || line.entry.genericName || "" : "") }
            }
            WkTag { id: side; x: parent.width - width - 14; y: 23 - height / 2; text: line.modelData.providerId === "order" ? "" : line.opened > 0 ? line.opened + (line.opened > 1 ? " ventanas" : " ventana") : root.kindOf(line.modelData) }
            HoverHandler { id: overLine; cursorShape: Qt.PointingHandCursor }
            TapHandler {
                onTapped: {
                    if (root.asking) {
                        root.obey(line.modelData);
                        return;
                    }
                    root.engine.pick(line.index);
                    root.engine.run(root.engine.selectedRow, null);
                }
            }
        }
    }
    WkText {
        visible: root.rows.length === 0 && (root.asking || root.engine !== null && !root.engine.busy)
        width: parent.width
        height: root.rowHeight
        horizontalAlignment: Text.AlignHCenter
        verticalAlignment: Text.AlignVCenter
        quiet: true
        text: root.asking ? "No conozco ese comando" : root.engine && root.engine.mode === "apps" ? "Ninguna app se llama así. Enter lo busca en internet." : "No encontré nada con ese nombre."
    }

    // what the chosen row can do; Tab comes down here
    ListView {
        id: deeds
        visible: root.acts.length > 0
        y: list.height + 6
        width: parent.width
        height: 28
        orientation: ListView.Horizontal
        spacing: 6
        clip: true
        boundsBehavior: Flickable.StopAtBounds
        model: root.acts
        currentIndex: root.acting ? root.action : 0
        onCurrentIndexChanged: positionViewAtIndex(currentIndex, ListView.Contain)
        delegate: Rectangle {
            id: act
            required property var modelData
            required property int index
            readonly property bool on: root.acting && root.action === index
            width: Math.min(220, Math.ceil(label.implicitWidth) + 24)
            height: 28
            radius: 14
            color: on ? WkInk.sel : overAct.hovered ? WkInk.lift : WkInk.field
            WkText { id: label; x: 12; width: parent.width - 24; anchors.verticalCenter: parent.verticalCenter; font.pixelSize: 12; color: act.on ? WkInk.inkOnSel : act.modelData.danger ? WkInk.amber : WkInk.fg2; text: act.modelData.text }
            HoverHandler { id: overAct; cursorShape: Qt.PointingHandCursor }
            TapHandler { onTapped: act.modelData.go() }
        }
    }

    // the line you write on, always at the foot
    Rectangle {
        id: ask
        y: root.height - height
        width: parent.width
        height: 44
        radius: 22
        color: WkInk.field
        Glyph { x: 16; anchors.verticalCenter: parent.verticalCenter; name: root.asking ? "chevron_right" : "search"; size: 20; ink: WkInk.sel }
        WkText { visible: input.text === "" && input.preeditText === ""; x: 48; anchors.verticalCenter: parent.verticalCenter; quiet: true; font.pixelSize: 15; text: "Busca, o escribe > para los comandos" }
        WkText { visible: !root.asking && root.engine !== null && root.engine.ghost !== ""; x: 46 + input.contentWidth; anchors.verticalCenter: parent.verticalCenter; opacity: 0.45; font.pixelSize: 15; text: root.engine ? root.engine.ghost : "" }
        TextInput {
            id: input
            x: 46
            width: parent.width - 62 - told.width
            anchors.verticalCenter: parent.verticalCenter
            focus: true
            clip: true
            color: WkInk.fg
            selectionColor: WkInk.sel
            selectedTextColor: WkInk.inkOnSel
            selectByMouse: true
            font.family: WkInk.sans
            font.pixelSize: 15
            font.weight: Font.DemiBold
            // read from the text itself: «asking» may still say what it was before
            onTextChanged: if (root.engine && !text.startsWith(">") && root.engine.query !== text) root.engine.query = text
            Keys.onPressed: event => root.press(event)
            cursorDelegate: Rectangle { width: 2; radius: 1; color: WkInk.sel; visible: input.cursorVisible }
        }
        WkTag { id: told; anchors.right: parent.right; anchors.rightMargin: 18; anchors.verticalCenter: parent.verticalCenter; text: root.flash !== "" ? root.flash : root.acting ? "Enter ejecuta" : "" }
    }
}
