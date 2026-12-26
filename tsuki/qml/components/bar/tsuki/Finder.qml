import QtQuick
import Quickshell
import Ryoku.Ui.Singletons
import Lithic

// The launcher's page, shaped for the hole: what you type in the middle, the
// results below, and what the chosen one can do at the foot. The search itself
// is Ryoku's engine.
FocusScope {
    id: root
    readonly property var engine: TsFind.engine
    readonly property var rows: engine ? engine.rows : []
    readonly property var row: engine ? engine.selectedRow : null
    readonly property real rowHeight: 44
    property string flash: ""
    // the keyboard is on the actions beside the list
    property bool acting: false
    property int action: 0
    implicitHeight: 438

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
        if (!r || !e || !r.primaryAction)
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
        root.acting = false;
        root.flash = "";
        input.forceActiveFocus();
    }
    function enter() {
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
            if (root.acting)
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
            else if (e.query !== "")
                e.query = "";
            else
                TsFind.dismissed();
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
            if (input.text !== root.engine.query)
                input.text = root.engine.query;
        }
        function onSelectedKeyChanged() { root.acting = false; }
        function onFlashed(text) { root.flash = ({ "Copied": "Copiado", "Press again to kill it": "Presiona otra vez para cerrarla", "Killed": "Cerrada" })[text] || text; wipe.restart(); }
    }
    Timer { id: wipe; interval: 2500; onTriggered: root.flash = "" }


    // the line you write on
    Item {
        id: ask
        x: 60
        width: parent.width - 120
        height: 40
        TsText { visible: input.text === "" && input.preeditText === ""; anchors.centerIn: parent; quiet: true; font.pixelSize: 19; text: "¿Qué buscas?" }
        TsText { visible: root.engine !== null && root.engine.ghost !== ""; x: input.x + (input.width + input.contentWidth) / 2; anchors.verticalCenter: parent.verticalCenter; opacity: 0.45; font.pixelSize: 19; text: root.engine ? root.engine.ghost : "" }
        TextInput {
            id: input
            width: parent.width
            anchors.verticalCenter: parent.verticalCenter
            horizontalAlignment: TextInput.AlignHCenter
            focus: true
            clip: true
            color: TsInk.fg
            selectionColor: TsInk.sel
            selectedTextColor: TsInk.inkOnSel
            selectByMouse: true
            font.family: TsInk.sans
            font.pixelSize: 19
            font.weight: Font.DemiBold
            onTextChanged: if (root.engine && root.engine.query !== text) root.engine.query = text
            Keys.onPressed: event => root.press(event)
            cursorDelegate: Rectangle { width: 2; radius: 1; color: TsInk.sel; visible: input.cursorVisible && input.text !== "" }
        }
    }
    Row {
        id: modes
        y: 48
        anchors.horizontalCenter: parent.horizontalCenter
        spacing: 2
        Repeater {
            model: root.engine ? root.engine.modes : []
            Rectangle {
                id: tab
                required property string modelData
                readonly property bool on: root.engine.mode === modelData
                width: name.implicitWidth + 22
                height: 26
                radius: 13
                color: on ? TsInk.sel : over.hovered ? TsInk.field : "transparent"
                TsText { id: name; anchors.centerIn: parent; font.pixelSize: 12; font.weight: Font.DemiBold; color: tab.on ? TsInk.inkOnSel : TsInk.fg2; text: root.modeNames[tab.modelData] || tab.modelData }
                HoverHandler { id: over; cursorShape: Qt.PointingHandCursor }
                TapHandler { onTapped: { root.engine.setMode(tab.modelData); input.forceActiveFocus(); } }
            }
        }
    }

    ListView {
        id: list
        y: 86
        width: parent.width
        height: root.rowHeight * 6
        clip: true
        boundsBehavior: Flickable.StopAtBounds
        model: root.rows
        currentIndex: root.engine ? root.engine.selectedIndex : -1
        onCurrentIndexChanged: if (currentIndex >= 0) positionViewAtIndex(currentIndex, ListView.Contain)
        delegate: Item {
            id: line
            required property var modelData
            required property int index
            readonly property bool on: root.engine !== null && root.engine.selectedIndex === index
            readonly property int opened: root.engine && modelData.providerId === "apps" ? root.engine.windowsFor(modelData).length : 0
            width: list.width
            height: root.rowHeight
            Rectangle { anchors.fill: parent; anchors.margins: 1; radius: height / 2; color: TsInk.field; opacity: line.on ? (root.acting ? 0.6 : 1) : overLine.hovered ? 0.45 : 0 }
            Image { id: icon; x: 13; anchors.verticalCenter: parent.verticalCenter; width: 26; height: 26; source: String(line.modelData.icon || ""); sourceSize: Qt.size(52, 52); fillMode: Image.PreserveAspectFit; asynchronous: true }
            Glyph {
                anchors.centerIn: icon
                visible: icon.status !== Image.Ready
                size: 20
                ink: line.on ? TsInk.sel : TsInk.fg2
                name: ({ calc: "calculate", web: "language", find: "draft", recent: "history", actions: "bolt", mpris: "music_note", windows: "select_window" })[line.modelData.providerId] || "apps"
            }
            TsText { x: 52; anchors.verticalCenter: parent.verticalCenter; width: side.x - x - 12; font.pixelSize: 14; font.weight: line.on ? Font.DemiBold : Font.Normal; color: line.on ? TsInk.fg : TsInk.fg2; text: line.modelData.title || "" }
            TsTag { id: side; x: parent.width - width - 18; anchors.verticalCenter: parent.verticalCenter; text: line.opened > 0 ? line.opened + (line.opened > 1 ? " ventanas" : " ventana") : root.kindOf(line.modelData) }
            HoverHandler { id: overLine; cursorShape: Qt.PointingHandCursor }
            TapHandler { onTapped: { root.engine.pick(line.index); root.engine.run(root.engine.selectedRow, null); } }
        }
    }
    TsText {
        visible: root.rows.length === 0 && root.engine !== null && !root.engine.busy
        y: 150
        width: parent.width
        horizontalAlignment: Text.AlignHCenter
        quiet: true
        wrapMode: Text.Wrap
        text: root.engine && root.engine.mode === "apps" ? "Ninguna app se llama así. Enter lo busca en internet." : "No encontré nada con ese nombre."
    }

    // what the chosen row can do; Tab comes down here
    ListView {
        id: deeds
        y: 362
        x: Math.max(50, (parent.width - contentWidth) / 2)
        width: parent.width - 2 * x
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
            color: on ? TsInk.sel : overAct.hovered ? TsInk.lift : TsInk.field
            TsText { id: label; x: 12; width: parent.width - 24; anchors.verticalCenter: parent.verticalCenter; font.pixelSize: 12; color: act.on ? TsInk.inkOnSel : act.modelData.danger ? TsInk.amber : TsInk.fg2; text: act.modelData.text }
            HoverHandler { id: overAct; cursorShape: Qt.PointingHandCursor }
            TapHandler { onTapped: act.modelData.go() }
        }
    }
    TsTag {
        y: 408
        width: parent.width
        horizontalAlignment: Text.AlignHCenter
        text: root.flash !== "" ? root.flash : root.engine && root.engine.busy ? "Buscando…" : root.acting ? "Enter ejecuta · Tab regresa" : "Enter abre · Tab acciones"
    }
}
