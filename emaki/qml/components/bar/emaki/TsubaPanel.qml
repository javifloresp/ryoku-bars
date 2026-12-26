import QtQuick

// Tsuba's agents: who waits for you first, then who works, then who finished.
// Press one to go to its pane.
Column {
    id: root
    signal done()
    spacing: 12
    onVisibleChanged: TsubaAgents.dated = visible
    readonly property bool quiet: TsubaAgents.waiting.length + TsubaAgents.working.length + TsubaAgents.finished.length === 0

    function go(agent) {
        root.done();
        TsubaAgents.open(agent);
    }

    component Group: Column {
        id: group
        property string title: ""
        property var agents: []
        property bool urgent: false
        width: root.width
        visible: agents.length > 0
        EmHead { title: group.title; note: String(group.agents.length) }
        Repeater {
            model: group.agents
            Item {
                id: row
                required property var modelData
                readonly property var plan: modelData.plan || null
                readonly property bool works: modelData.estado === "trabaja"
                width: group.width
                height: words.height + 16
                opacity: hover.hovered || group.urgent ? 1 : 0.86
                Column {
                    id: words
                    y: 8
                    width: parent.width
                    spacing: 3
                    Item {
                        width: parent.width
                        height: name.height
                        EmText { id: name; width: parent.width - side.width - 14; color: group.urgent ? EmInk.alarm : EmInk.ink; font.underline: hover.hovered; text: row.modelData.nombre }
                        EmText {
                            id: side
                            anchors.right: parent.right
                            anchors.verticalCenter: parent.verticalCenter
                            quiet: true
                            font.pixelSize: 11
                            text: !row.works ? TsubaAgents.age(row.modelData.desde) : row.modelData.contexto === null ? "" : row.modelData.contexto + " % de contexto"
                        }
                    }
                    EmText { width: parent.width; visible: text !== ""; quiet: true; font.pixelSize: 13; text: row.plan ? row.plan.nombre + ", " + row.plan.hechas + " de " + row.plan.total : row.modelData.dice || "" }
                    Item { visible: row.plan !== null; width: parent.width; height: 6; EmLine { anchors.bottom: parent.bottom; width: parent.width; part: row.plan ? row.plan.hechas / Math.max(1, row.plan.total) : 0 } }
                }
                HoverHandler { id: hover; cursorShape: Qt.PointingHandCursor }
                TapHandler { gesturePolicy: TapHandler.ReleaseWithinBounds; onTapped: root.go(row.modelData) }
            }
        }
    }
    Group { title: "Te esperan"; agents: TsubaAgents.waiting; urgent: true }
    Group { title: "Trabajan"; agents: TsubaAgents.working }
    Group { title: "Terminaron"; agents: TsubaAgents.finished }
    EmText { visible: root.quiet; quiet: true; text: TsubaAgents.agents.length > 0 ? "Nadie trabaja ahora." : "No hay agentes abiertos." }
    EmPress { visible: root.quiet; text: "Abrir Tsuba"; onClicked: root.go(null) }
}
