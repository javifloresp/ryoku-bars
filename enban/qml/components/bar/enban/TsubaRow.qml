import QtQuick
import QtQuick.Shapes
import Lithic

// One of Tsuba's agents. Its record says how it is, and the ring around it how
// full its memory is. It has room for all of what it says when it waits for you.
Rectangle {
    id: root
    signal pressed()
    property var fact: null
    property bool chosen: false
    // up to four lines for what it says, instead of one
    property bool roomy: false
    // how long it has been so
    property string age: ""
    readonly property color ink: !fact ? EnInk.fg3 : fact.calls ? EnInk.amber : fact.rank < 3 ? EnInk.sel : EnInk.fg3
    readonly property bool full: fact !== null && fact.memory >= 80
    readonly property var plan: fact ? fact.plan : null
    radius: 18
    color: over.hovered || chosen ? EnInk.field : EnInk.card
    clip: true

    Rectangle {
        anchors.fill: parent
        radius: parent.radius
        visible: root.fact !== null && root.fact.calls
        gradient: Gradient {
            orientation: Gradient.Horizontal
            GradientStop { position: 0; color: Qt.alpha(EnInk.amber, 0.2) }
            GradientStop { position: 0.7; color: Qt.alpha(EnInk.amber, 0) }
        }
    }
    Item {
        x: 14
        anchors.verticalCenter: parent.verticalCenter
        width: 52
        height: 52
        Rectangle { anchors.centerIn: parent; width: 40; height: 40; radius: 20; color: Qt.tint(EnInk.ground, Qt.alpha(root.ink, 0.22)) }
        Glyph { anchors.centerIn: parent; name: root.fact ? root.fact.sign : ""; size: 21; filled: true; ink: root.ink }
        Shape {
            anchors.fill: parent
            visible: root.fact !== null && root.fact.memory >= 0
            preferredRendererType: Shape.CurveRenderer
            ShapePath { strokeColor: EnInk.lift; strokeWidth: 3; fillColor: "transparent"; PathAngleArc { centerX: 26; centerY: 26; radiusX: 24; radiusY: 24; startAngle: 0; sweepAngle: 360 } }
            ShapePath {
                strokeColor: root.full ? EnInk.amber : root.ink
                strokeWidth: root.fact && root.fact.memory > 0 ? 3 : -1
                fillColor: "transparent"
                capStyle: ShapePath.RoundCap
                PathAngleArc { centerX: 26; centerY: 26; radiusX: 24; radiusY: 24; startAngle: -90; sweepAngle: 3.6 * Math.max(0, root.fact ? root.fact.memory : 0) }
            }
        }
    }
    Column {
        x: 80
        width: side.x - x - 14
        anchors.verticalCenter: parent.verticalCenter
        spacing: 3
        Item {
            width: parent.width
            height: name.height
            EnText { id: name; objectName: "nombre"; width: Math.min(implicitWidth, parent.width - kind.implicitWidth - 8); font.pixelSize: 15; font.weight: Font.DemiBold; text: root.fact ? root.fact.name : "" }
            EnTag { id: kind; x: name.width + 8; anchors.baseline: name.baseline; text: root.fact ? root.fact.kind : "" }
        }
        EnText { objectName: "dice"; width: parent.width; font.pixelSize: 12; color: root.fact && root.fact.calls ? EnInk.fg : EnInk.fg2; wrapMode: root.roomy ? Text.Wrap : Text.NoWrap; maximumLineCount: root.roomy ? 4 : 1; text: root.fact ? root.fact.says : "" }
        Item {
            visible: root.plan !== null
            width: parent.width
            height: 15
            // one step for each task, while they can be told apart
            readonly property bool steps: root.plan !== null && root.plan.total <= 12
            Row {
                visible: parent.steps
                anchors.verticalCenter: parent.verticalCenter
                spacing: 3
                Repeater {
                    model: root.plan && root.plan.total <= 12 ? root.plan.total : 0
                    Rectangle { required property int index; width: (132 - 3 * (root.plan.total - 1)) / root.plan.total; height: 5; radius: 2.5; color: index < root.plan.done ? root.ink : EnInk.lift }
                }
            }
            EnLine { visible: !parent.steps; width: 132; anchors.verticalCenter: parent.verticalCenter; ink: root.ink; part: root.plan ? root.plan.done / root.plan.total : 0 }
            EnTag { x: 142; width: parent.width - x; anchors.verticalCenter: parent.verticalCenter; color: EnInk.fg2; font.features: { "tnum": 1 }; text: root.plan ? root.plan.done + " de " + root.plan.total + " · " + root.plan.name : "" }
        }
    }
    Row {
        id: side
        anchors.right: parent.right
        anchors.rightMargin: 16
        anchors.verticalCenter: parent.verticalCenter
        spacing: 14
        Column {
            width: 74
            EnText { objectName: "hace"; anchors.right: parent.right; font.pixelSize: 17; font.weight: Font.Bold; font.features: { "tnum": 1 }; color: root.fact && root.fact.calls ? EnInk.amber : EnInk.fg; text: root.age }
            EnTag { anchors.right: parent.right; text: root.fact ? root.fact.since : "" }
        }
        Column {
            width: 52
            EnText { objectName: "contexto"; anchors.right: parent.right; font.pixelSize: 17; font.weight: Font.Bold; font.features: { "tnum": 1 }; color: root.full ? EnInk.amber : root.fact && root.fact.memory >= 0 ? EnInk.fg : EnInk.fg3; text: root.fact && root.fact.memory >= 0 ? root.fact.memory + "%" : "–" }
            EnTag { anchors.right: parent.right; text: "contexto" }
        }
    }
    HoverHandler { id: over; enabled: root.enabled; cursorShape: Qt.PointingHandCursor }
    TapHandler { gesturePolicy: TapHandler.ReleaseWithinBounds; onTapped: root.pressed() }
}
