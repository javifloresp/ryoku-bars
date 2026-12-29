import QtQuick
import Lithic

// Tsuba's agents: who waits for you first, then who works, then who finished.
// Press one, or Enter, to go to its pane.
Item {
    id: root
    signal done()
    property bool live: false
    property bool calm: false
    readonly property var hints: agents.length > 0 ? [["↑ ↓", "Elegir"], ["Entrar", "Ir al agente"]] : [["Entrar", "Abrir Tsuba"]]
    readonly property var agents: TsubaAgents.waiting.concat(TsubaAgents.working, TsubaAgents.finished, TsubaAgents.agents.filter(a => ["espera", "error", "trabaja", "listo"].indexOf(a.estado) < 0))
    property int at: 0
    onLiveChanged: { TsubaAgents.dated = live; if (live) at = 0; }
    implicitWidth: 680
    implicitHeight: 96 + (agents.length > 0 ? 12 + agents.length * 84 - 8 : 132)

    function go(agent) {
        root.done();
        TsubaAgents.open(agent);
    }
    function key(event) {
        if (event.key === Qt.Key_Up || event.key === Qt.Key_Down) {
            root.at = Math.max(0, Math.min(root.agents.length - 1, root.at + (event.key === Qt.Key_Up ? -1 : 1)));
            const y = root.at * 84;
            list.contentY = Math.max(Math.min(list.contentY, y), y + 76 - list.height, 0);
        } else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
            root.go(root.agents[root.at] || null);
        } else {
            return false;
        }
        return true;
    }

    Row {
        spacing: 12
        Repeater {
            model: [["Te esperan", TsubaAgents.waiting.length, "notifications_active", true], ["Trabajan", TsubaAgents.working.length, "bolt", false], ["Terminaron", TsubaAgents.finished.length, "check_circle", false]]
            AwCard {
                id: sum
                required property var modelData
                readonly property bool some: modelData[1] > 0
                readonly property color ink: !some ? AwInk.fg3 : modelData[3] ? AwInk.amber : AwInk.sel
                width: (680 - 24) / 3
                height: 96
                AwText { x: 18; y: 8; font.pixelSize: 44; font.weight: Font.Bold; font.features: { "tnum": 1 }; color: sum.some ? sum.modelData[3] ? AwInk.amber : AwInk.fg : AwInk.fg3; text: String(sum.modelData[1]) }
                AwText { x: 18; y: 64; color: AwInk.fg2; text: sum.modelData[0] }
                Glyph { anchors.right: parent.right; anchors.rightMargin: 18; y: 18; name: sum.modelData[2]; size: 28; filled: true; ink: sum.ink }
            }
        }
    }
    AwCard {
        visible: root.agents.length === 0
        y: 108
        width: parent.width
        height: 120
        AwMark { x: 28; anchors.verticalCenter: parent.verticalCenter; width: 56; height: 56; idle: true }
        Column {
            x: 108
            anchors.verticalCenter: parent.verticalCenter
            spacing: 8
            AwText { font.pixelSize: 16; font.weight: Font.DemiBold; text: "No hay agentes abiertos" }
            AwPress { text: "Abrir Tsuba"; onClicked: root.go(null) }
        }
    }
    Flickable {
        id: list
        y: 108
        width: parent.width
        height: root.height - y
        contentHeight: root.agents.length * 84 - 8
        interactive: contentHeight > height + 1
        boundsBehavior: Flickable.StopAtBounds
        clip: interactive
        Repeater {
            model: root.agents.length
            AwCard {
                id: row
                required property int index
                readonly property var agent: root.agents[index] || ({})
                readonly property var plan: agent.plan || null
                readonly property bool calls: agent.estado === "espera" || agent.estado === "error"
                readonly property bool works: agent.estado === "trabaja"
                readonly property color ink: calls ? AwInk.amber : works ? AwInk.sel : AwInk.fg3
                readonly property bool full: agent.contexto !== null && agent.contexto >= 80
                objectName: "agente-" + index
                y: index * 84
                width: 680
                height: 76
                color: over.hovered || root.at === index ? AwInk.field : AwInk.card
                Behavior on color { ColorAnimation { duration: Prefs.ms(130) } }
                Rectangle { x: 16; anchors.verticalCenter: parent.verticalCenter; width: 40; height: 40; radius: 13; color: Qt.tint(AwInk.ground, Qt.alpha(row.ink, 0.2)); Glyph { anchors.centerIn: parent; name: row.agent.estado === "error" ? "error" : row.calls ? "notifications_active" : row.works ? "bolt" : row.agent.estado === "listo" ? "check" : "terminal"; size: 21; filled: true; ink: row.ink } }
                Column {
                    x: 72
                    width: 370
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 3
                    AwText { width: parent.width; font.pixelSize: 15; font.weight: Font.DemiBold; text: row.agent.nombre || "" }
                    AwText { width: parent.width; font.pixelSize: 12; color: row.calls ? AwInk.amber : AwInk.fg2; text: row.plan ? row.plan.nombre + ", " + row.plan.hechas + " de " + row.plan.total : row.agent.dice || (row.works ? "Trabajando" : row.calls ? "Te espera" : row.agent.estado === "listo" ? "Terminó" : "En calma") }
                    AwLine { visible: row.plan !== null; width: parent.width; height: 7; part: row.plan ? row.plan.hechas / Math.max(1, row.plan.total) : 0 }
                }
                // how long it has been so, and how full its memory is
                Column {
                    x: 470
                    width: 80
                    anchors.verticalCenter: parent.verticalCenter
                    AwText { font.pixelSize: 15; font.weight: Font.DemiBold; font.features: { "tnum": 1 }; text: TsubaAgents.age(row.agent.desde) }
                    AwTag { text: row.calls ? "esperando" : row.works ? "trabajando" : "desde que paró" }
                }
                Column {
                    visible: row.agent.contexto !== null && row.agent.contexto !== undefined
                    x: 566
                    width: 96
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 5
                    Item {
                        width: parent.width
                        height: 18
                        AwTag { anchors.bottom: parent.bottom; text: "Contexto" }
                        AwText { anchors.right: parent.right; anchors.bottom: parent.bottom; font.weight: Font.DemiBold; font.features: { "tnum": 1 }; color: row.full ? AwInk.amber : AwInk.fg; text: (row.agent.contexto || 0) + "%" }
                    }
                    AwLine { width: parent.width; part: (row.agent.contexto || 0) / 100; alarm: row.full }
                }
                HoverHandler { id: over; cursorShape: Qt.PointingHandCursor }
                TapHandler { gesturePolicy: TapHandler.ReleaseWithinBounds; onTapped: root.go(row.agent) }
            }
        }
    }
}
