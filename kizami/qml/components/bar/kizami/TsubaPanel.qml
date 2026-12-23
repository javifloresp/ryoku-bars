import QtQuick
import Lithic

// Tsuba's agents: who waits for you first, then who works, then who finished.
// Press one to go to its pane.
Column {
    id: root
    signal done()
    spacing: 14
    onVisibleChanged: TsubaAgents.dated = visible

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
        Heading { title: group.title; mark: String(group.agents.length).padStart(2, "0") }
        Repeater {
            model: group.agents
            Item {
                id: row
                required property var modelData
                readonly property var plan: modelData.plan
                readonly property bool works: modelData.estado === "trabaja"
                readonly property string says: plan ? plan.nombre + ", " + plan.hechas + " de " + plan.total : modelData.dice
                width: group.width
                height: words.height + 18

                CutRect {
                    width: parent.width
                    height: parent.height
                    cut: 5
                    fill: Lithic.field
                    opacity: group.urgent ? 1 : hover.hovered ? 0.6 : 0
                    Behavior on opacity { NumberAnimation { duration: Prefs.ms(120) } }
                }
                Column {
                    id: words
                    x: 10
                    y: 9
                    width: parent.width - 20
                    spacing: 2
                    Item {
                        width: parent.width
                        height: name.height
                        Label {
                            id: name
                            width: parent.width - side.width - 16
                            typeRole: "body"
                            font.weight: Font.DemiBold
                            ink: group.urgent ? Lithic.goldInk : Lithic.fg
                            textFormat: Text.PlainText
                            elide: Text.ElideRight
                            text: row.modelData.nombre
                        }
                        Label {
                            id: side
                            anchors.right: parent.right
                            anchors.verticalCenter: parent.verticalCenter
                            typeRole: "monoSm"
                            ink: group.urgent ? Lithic.goldInk : Lithic.fg3
                            text: !row.works ? TsubaAgents.age(row.modelData.desde)
                                : row.modelData.contexto === null ? "" : row.modelData.contexto + " % de contexto"
                        }
                    }
                    Label {
                        width: parent.width
                        visible: text !== ""
                        typeRole: "detail"
                        textFormat: Text.PlainText
                        elide: Text.ElideRight
                        wrapMode: Text.NoWrap
                        text: row.says
                    }
                    Item {
                        visible: row.plan !== null && row.plan.total > 0
                        width: parent.width
                        height: 10
                        // past this many the steps are too thin to count
                        readonly property int steps: row.plan ? Math.min(24, row.plan.total) : 0
                        readonly property real part: row.plan ? row.plan.hechas / Math.max(1, row.plan.total) : 0
                        Row {
                            id: steps
                            anchors.bottom: parent.bottom
                            spacing: 3
                            Repeater {
                                model: steps.parent.steps
                                Rectangle {
                                    required property int index
                                    readonly property int filled: Math.floor(steps.parent.part * steps.parent.steps)
                                    width: (words.width - 3 * (steps.parent.steps - 1)) / steps.parent.steps
                                    height: 4
                                    color: index < filled ? Lithic.fg2 : index === filled && row.works ? Lithic.gold : Lithic.vein
                                }
                            }
                        }
                    }
                }
                HoverHandler { id: hover; cursorShape: Qt.PointingHandCursor }
                TapHandler { gesturePolicy: TapHandler.ReleaseWithinBounds; onTapped: root.go(row.modelData) }
            }
        }
    }

    Group { title: "Te esperan"; agents: TsubaAgents.waiting; urgent: true }
    Group { title: "Trabajan"; agents: TsubaAgents.working }
    Group { title: "Terminaron"; agents: TsubaAgents.finished }

    readonly property bool quiet: TsubaAgents.waiting.length + TsubaAgents.working.length + TsubaAgents.finished.length === 0
    Label {
        visible: root.quiet
        typeRole: "body"
        inkRole: "fg2"
        text: TsubaAgents.agents.length > 0 ? "Nadie trabaja ahora." : "No hay agentes abiertos."
    }
    Plaque { visible: root.quiet; small: true; text: "Abrir Tsuba"; onClicked: root.go(null) }
}
