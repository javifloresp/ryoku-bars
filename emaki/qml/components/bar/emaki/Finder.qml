import QtQuick
import QtQuick.Effects
import Quickshell
import Ryoku.Ui.Singletons
import Lithic
import "enso.js" as Stroke

// The launcher's page: what you type, the results written in ink and, beside
// them, what the chosen one can do. The search itself is Ryoku's engine.
FocusScope {
    id: root
    readonly property var engine: EmFind.engine
    readonly property var rows: engine ? engine.rows : []
    readonly property var row: engine ? engine.selectedRow : null
    readonly property real rowHeight: 46
    property string flash: ""
    // the keyboard is on the actions beside the list
    property bool acting: false
    property int action: 0
    implicitHeight: 500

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
                EmFind.dismissed();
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
        width: parent.width
        height: 44
        EmText { visible: input.text === "" && input.preeditText === ""; anchors.verticalCenter: parent.verticalCenter; quiet: true; font.pixelSize: 22; text: "Busca una app, un archivo o una cuenta" }
        EmText { visible: root.engine !== null && root.engine.ghost !== ""; x: input.contentWidth; anchors.verticalCenter: parent.verticalCenter; opacity: 0.45; font.pixelSize: 22; text: root.engine ? root.engine.ghost : "" }
        TextInput {
            id: input
            width: modes.x - 20
            anchors.verticalCenter: parent.verticalCenter
            focus: true
            clip: true
            color: EmInk.ink
            selectionColor: EmInk.soft
            selectedTextColor: EmInk.paper
            selectByMouse: true
            font.family: EmInk.mincho
            font.pixelSize: 22
            onTextChanged: if (root.engine && root.engine.query !== text) root.engine.query = text
            Keys.onPressed: event => root.press(event)
            cursorDelegate: Rectangle {
                width: 1.5
                color: EmInk.alarm
                visible: input.cursorVisible
            }
        }
        Row {
            id: modes
            x: parent.width - width
            anchors.verticalCenter: parent.verticalCenter
            spacing: 18
            Repeater {
                model: root.engine ? root.engine.modes : []
                Item {
                    id: tab
                    required property string modelData
                    readonly property bool on: root.engine.mode === modelData
                    width: name.implicitWidth
                    height: 26
                    EmTag { id: name; anchors.verticalCenter: parent.verticalCenter; quiet: !tab.on && !over.hovered; text: root.modeNames[tab.modelData] || tab.modelData }
                    Rectangle { visible: tab.on; anchors.bottom: parent.bottom; width: parent.width; height: 1; color: EmInk.seal }
                    HoverHandler { id: over; cursorShape: Qt.PointingHandCursor }
                    TapHandler { onTapped: { root.engine.setMode(tab.modelData); input.forceActiveFocus(); } }
                }
            }
        }
        Rectangle { anchors.bottom: parent.bottom; width: parent.width; height: 1; color: EmInk.line }
    }

    ListView {
        id: list
        y: 56
        width: Math.round(parent.width * 0.56)
        height: root.rowHeight * 8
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
            Image {
                visible: line.on
                x: -4
                y: 1
                width: parent.width
                height: parent.height - 2
                opacity: root.acting ? 0.07 : 0.14
                source: line.on ? Stroke.flat(String(EmInk.ink)) : ""
                sourceSize: Qt.size(1000, 92)
                fillMode: Image.Stretch
            }
            Text {
                width: 30
                anchors.verticalCenter: parent.verticalCenter
                horizontalAlignment: Text.AlignHCenter
                text: EmInk.numeral(line.index + 1)
                color: line.on ? EmInk.seal : EmInk.soft
                font.family: EmInk.brush
                font.pixelSize: line.index > 9 ? 11 : 15
            }
            Item {
                x: 42
                anchors.verticalCenter: parent.verticalCenter
                width: 28
                height: 28
                Image { id: icon; anchors.fill: parent; visible: false; source: String(line.modelData.icon || ""); sourceSize: Qt.size(56, 56); fillMode: Image.PreserveAspectFit; asynchronous: true }
                MultiEffect { anchors.fill: parent; visible: icon.status === Image.Ready; source: icon; saturation: line.on ? 0 : -1; opacity: line.on ? 1 : 0.72 }
                EmKanji {
                    anchors.centerIn: parent
                    visible: icon.status !== Image.Ready
                    opacity: line.on ? 1 : 0.7
                    text: ({ calc: "算", web: "網", find: "蔵", recent: "蔵", actions: "力", mpris: "曲", windows: "機" })[line.modelData.providerId] || "探"
                }
            }
            Column {
                x: 84
                anchors.verticalCenter: parent.verticalCenter
                width: parent.width - 84 - 30
                EmText { width: parent.width; font.pixelSize: 15; opacity: line.on ? 1 : 0.86; text: line.modelData.title || "" }
                EmTag { width: parent.width; height: 12; font.pixelSize: 8; text: line.opened > 1 ? root.kindOf(line.modelData) + " · " + line.opened + " ventanas" : root.kindOf(line.modelData) }
            }
            Rectangle { visible: line.opened > 0; x: parent.width - 18; anchors.verticalCenter: parent.verticalCenter; width: 5; height: 5; radius: 3; color: line.on ? EmInk.ink : EmInk.soft }
            HoverHandler { cursorShape: Qt.PointingHandCursor }
            TapHandler { onTapped: { root.engine.pick(line.index); root.engine.run(root.engine.selectedRow, null); } }
        }
    }
    EmText {
        visible: root.rows.length === 0 && root.engine !== null && !root.engine.busy
        y: 76
        width: list.width
        quiet: true
        wrapMode: Text.Wrap
        text: root.engine && root.engine.mode === "apps" ? "Ninguna app se llama así. Enter lo busca en internet." : "No encontré nada con ese nombre."
    }

    Rectangle { x: list.width + 18; y: 62; width: 1; height: list.height - 12; color: EmInk.line }
    Column {
        id: lead
        visible: root.row !== null
        x: list.width + 46
        y: 62
        width: parent.width - x
        spacing: 3
        Image {
            readonly property string preview: root.row ? String(root.row.preview || "") : ""
            visible: status === Image.Ready
            width: preview !== "" ? parent.width : 72
            height: preview !== "" ? 130 : 72
            source: preview || (root.row ? String(root.row.icon || "") : "")
            sourceSize: Qt.size(480, 288)
            fillMode: Image.PreserveAspectFit
            horizontalAlignment: Image.AlignLeft
            asynchronous: true
        }
        Item { width: 1; height: 8 }
        EmText { width: parent.width; font.pixelSize: root.row && root.row.providerId === "calc" ? 34 : 24; fontSizeMode: Text.HorizontalFit; minimumPixelSize: 15; text: root.row ? root.row.title || "" : "" }
        EmText {
            readonly property var entry: root.row && root.engine ? root.engine.appEntry(root.row) : null
            width: parent.width
            visible: text !== ""
            quiet: true
            wrapMode: Text.Wrap
            maximumLineCount: 2
            text: entry ? String(entry.comment || "") : root.row ? String(root.row.subtitle || "") : ""
        }
        Item { width: 1; height: 10 }
        Repeater {
            model: root.acts
            Item {
                id: act
                required property var modelData
                required property int index
                readonly property bool on: root.acting && root.action === index
                width: lead.width
                height: 34
                EmText { anchors.verticalCenter: parent.verticalCenter; width: parent.width - hint.width - 10; font.pixelSize: 14; color: act.modelData.danger ? EmInk.alarm : EmInk.ink; opacity: act.on || overAct.hovered || !root.acting ? 1 : 0.6; text: act.modelData.text }
                EmTag { id: hint; anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter; font.pixelSize: 8; text: act.modelData.hint }
                Rectangle { anchors.bottom: parent.bottom; width: parent.width; height: act.on ? 1.5 : 1; color: act.on ? EmInk.ink : EmInk.line }
                HoverHandler { id: overAct; cursorShape: Qt.PointingHandCursor }
                TapHandler { onTapped: act.modelData.go() }
            }
        }
    }

    Item {
        y: parent.implicitHeight - 26
        width: parent.width
        height: 16
        EmTag { anchors.verticalCenter: parent.verticalCenter; text: root.flash !== "" ? root.flash : root.acting ? "Enter ejecuta · Tab regresa" : "Enter abre · Tab acciones · Ctrl+1 a 5 filtra · Esc cierra" }
        EmTag { anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter; text: root.engine && root.engine.busy ? "Buscando" : root.rows.length === 1 ? "1 resultado" : root.rows.length + " resultados" }
    }
}
