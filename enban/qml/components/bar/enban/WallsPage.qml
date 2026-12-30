import QtQuick
import Lithic

// The wallpapers as a row of leaning cards: the one in the middle is wide, and the
// rest are slices of theirs. Putting one up leaves the window open, to see the
// colours of everything follow it.
Item {
    id: root
    property bool live: false
    // the width of the screen
    property real room: 2560
    implicitWidth: Math.min(1240, room - 20)
    implicitHeight: 404
    readonly property var springs: [head.spring, fan, foot.spring]
    readonly property var loose: [pos, flash]
    signal stirred()

    // --- which ones -----------------------------------------------------------

    property string kind: "all"
    // a place in tones, or -1
    property int tone: -1
    // the families of colour, by the hue Ryogami gives each one; 99 has none
    readonly property var tones: [
        { name: "Rojos", ink: "#e5534b", hues: [0] }, { name: "Naranjas y amarillos", ink: "#eda13b", hues: [1, 2] },
        { name: "Verdes", ink: "#5cb567", hues: [3, 4, 5] }, { name: "Celestes", ink: "#45c1d6", hues: [6] },
        { name: "Azules", ink: "#4f86ea", hues: [7] }, { name: "Morados", ink: "#8b6be8", hues: [8, 9] },
        { name: "Rosas", ink: "#e872ab", hues: [10, 11] }, { name: "Grises", ink: "#9a9a9a", hues: [99] }
    ]
    readonly property var list: Walls.all.filter(w => (kind === "all" || w.video === (kind === "video")) && (tone < 0 || tones[tone].hues.indexOf(w.hue) >= 0))
    property int at: 0
    readonly property var wall: list[at] || null

    // the one that was in the middle stays there if it is still in the row
    property string kept: ""
    onListChanged: settle()
    function settle() {
        const here = list.findIndex(w => w.path === kept);
        at = here < 0 ? 0 : here;
        pos.to = at;
        pos.snap();
    }
    function pick(which, hue) {
        kind = which;
        tone = hue;
        fan.to = 0;
        fan.snap();
        fan.send(1, 0, 0.5, 1);
        stirred();
    }
    onLiveChanged: {
        if (!live) {
            cool.restart();
            return;
        }
        cool.stop();
        Walls.wanted = true;
        Walls.failed = false;
        warm = true;
        kind = "all";
        tone = -1;
        kept = Walls.current;
        settle();
    }
    // the first time, which one is up is known after the window opens
    Connections {
        target: Walls
        function onCurrentChanged() {
            if (root.live && root.kept === "") {
                root.kept = Walls.current;
                root.settle();
            }
        }
    }
    // closed, the pictures are let go
    property bool warm: false
    Timer { id: cool; interval: 900; onTriggered: root.warm = false }

    // --- moving along ---------------------------------------------------------

    EnSpring { id: pos; grain: 0.001 }
    EnSpring { id: fan; grain: 0.002 }
    EnSpring { id: flash; grain: 0.004 }
    function go(n) {
        n = Math.max(0, Math.min(list.length - 1, n));
        if (list.length === 0 || n === at)
            return;
        at = n;
        kept = list[n].path;
        Walls.failed = false;
        // from far away only the last stretch is travelled
        if (Math.abs(n - pos.value) > 9)
            pos.value = n - 7 * Math.sign(n - pos.value);
        pos.send(n, 0, 0.42, Prefs.s.bounce ? 0.86 : 1);
        stirred();
    }
    function put() {
        if (!live || !wall || Walls.going !== "" || wall.path === Walls.current)
            return;
        Walls.put(wall.path);
        flash.value = 1;
        flash.send(0, 0, 0.6, 1);
        stirred();
    }
    function chance() {
        if (list.length < 2)
            return;
        const n = Math.floor(Math.random() * (list.length - 1));
        go(n < at ? n : n + 1);
        put();
    }
    function key(event) {
        const by = { [Qt.Key_Left]: -1, [Qt.Key_Right]: 1, [Qt.Key_PageUp]: -5, [Qt.Key_PageDown]: 5, [Qt.Key_Home]: -list.length, [Qt.Key_End]: list.length }[event.key];
        if (by !== undefined)
            go(at + by);
        else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter)
            event.isAutoRepeat || put();
        else
            return false;
        return true;
    }

    // --- what is seen ---------------------------------------------------------

    component Chip: Rectangle {
        id: chip
        signal chosen()
        property alias text: words.text
        property bool on: false
        width: words.implicitWidth + 24
        height: 30
        radius: 11
        color: on ? EnInk.sel : over.hovered ? EnInk.lift : EnInk.field
        EnText { id: words; anchors.centerIn: parent; font.weight: Font.DemiBold; color: chip.on ? EnInk.inkOnSel : EnInk.fg2 }
        HoverHandler { id: over; cursorShape: Qt.PointingHandCursor }
        TapHandler { gesturePolicy: TapHandler.ReleaseWithinBounds; onTapped: chip.chosen() }
    }
    Piece {
        id: head
        x: 20
        y: 16
        width: parent.width - 40
        height: 40
        Row {
            anchors.verticalCenter: parent.verticalCenter
            spacing: 6
            Repeater {
                model: [{ kind: "all", text: "Todos" }, { kind: "photo", text: "Fotos" }, { kind: "video", text: "Videos" }]
                Chip { required property var modelData; objectName: "fondos-" + modelData.kind; text: modelData.text; on: root.kind === modelData.kind; onChosen: root.pick(modelData.kind, root.tone) }
            }
            Item { width: 10; height: 1 }
            Repeater {
                model: root.tones
                Item {
                    id: drop
                    required property var modelData
                    required property int index
                    objectName: "tono-" + index
                    width: 26
                    height: 30
                    Rectangle { anchors.centerIn: parent; width: 24; height: 24; radius: 12; color: "transparent"; border.width: 2; border.color: root.tone === drop.index ? EnInk.fg : "transparent" }
                    Rectangle { anchors.centerIn: parent; width: near.hovered ? 17 : 14; height: width; radius: width / 2; color: drop.modelData.ink }
                    HoverHandler { id: near; cursorShape: Qt.PointingHandCursor; onHoveredChanged: if (hovered) hint.text = drop.modelData.name; else if (hint.text === drop.modelData.name) hint.text = "" }
                    // again to let it go
                    TapHandler { gesturePolicy: TapHandler.ReleaseWithinBounds; onTapped: root.pick(root.kind, root.tone === drop.index ? -1 : drop.index) }
                }
            }
            Item { width: 4; height: 1 }
            EnTag { id: hint; anchors.verticalCenter: parent.verticalCenter }
        }
        EnRound { objectName: "al-azar"; anchors.right: parent.right; icon: "casino"; enabled: root.list.length > 1; onClicked: root.chance() }
    }

    Item {
        id: strip
        objectName: "fondos"
        readonly property real thin: 92
        readonly property real wide: Math.min(440, root.width * 0.5)
        readonly property real gap: 10
        readonly property real rake: 44
        // from the middle of one to the middle of the next, beside the wide one
        readonly property real first: (wide + thin) / 2 + gap
        readonly property int count: 2 * Math.ceil((root.implicitWidth / 2 - wide / 2) / (thin + gap)) + 5
        y: 72
        width: parent.width
        height: 250
        visible: fan.value > 0.004
        // The cards are lent: as one goes out at a side it comes in at the other.
        Repeater {
            model: strip.count
            Item {
                id: card
                required property int index
                readonly property int nth: index + strip.count * Math.round((pos.value - index) / strip.count)
                readonly property var wall: root.list[nth] || null
                readonly property real off: nth - pos.value
                readonly property real near: Math.max(0, 1 - Math.abs(off))
                readonly property real far: Math.abs(off)
                readonly property real middle: Math.sign(off) * (far < 1 ? far * strip.first : strip.first + (far - 1) * (strip.thin + strip.gap))
                objectName: "fondo-" + nth
                width: strip.thin + (strip.wide - strip.thin) * near + strip.rake
                height: strip.height
                // it opens like a hand of cards, from the middle out
                x: strip.width / 2 + middle * (0.6 + 0.4 * fan.value) - width / 2
                opacity: Math.max(0, Math.min(1, fan.value * 5 - far * 0.55))
                visible: wall !== null && opacity > 0
                Image {
                    id: still
                    visible: false
                    asynchronous: true
                    cache: false
                    mipmap: true
                    source: root.warm && card.wall && card.wall.thumb ? "file://" + card.wall.thumb.split("/").map(encodeURIComponent).join("/") : ""
                }
                ShaderEffect {
                    anchors.fill: parent
                    property var source: still
                    property real rake: strip.rake
                    property real shade: 0.5 + 0.5 * card.near + (press.containsMouse ? 0.2 * (1 - card.near) : 0)
                    property real glow: flash.value * card.near
                    property real drift: card.off * 0.16
                    property real ready: still.status === Image.Ready ? 1 : 0
                    property vector2d size: Qt.vector2d(width, height)
                    property vector2d pic: Qt.vector2d(Math.max(1, still.implicitWidth), Math.max(1, still.implicitHeight))
                    property color ground: EnInk.card
                    property color edge: card.wall && card.wall.path === Walls.current ? EnInk.sel : "transparent"
                    fragmentShader: "card.frag.qsb"
                }
                MouseArea {
                    id: press
                    x: strip.rake / 2
                    width: parent.width - strip.rake
                    height: parent.height
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: card.nth === root.at ? root.put() : root.go(card.nth)
                }
            }
        }
        WheelHandler {
            acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
            // a touchpad sends the notch of a wheel in many small parts
            property real owed: 0
            onWheel: event => {
                owed -= (Math.abs(event.angleDelta.x) > Math.abs(event.angleDelta.y) ? event.angleDelta.x : event.angleDelta.y) / 120;
                const steps = Math.trunc(owed);
                owed -= steps;
                if (steps !== 0)
                    root.go(root.at + steps);
            }
        }
    }
    EnText {
        anchors.centerIn: strip
        visible: root.list.length === 0 && fan.value > 0.5
        quiet: true
        text: Walls.all.length === 0 ? "Ryoku todavía no tiene fondos en su lista" : "No hay fondos así"
    }

    Piece {
        id: foot
        x: 24
        y: 338
        width: parent.width - 48
        height: 46
        visible: spring.value > 0.004 && root.wall !== null
        Column {
            width: parent.width - 260
            spacing: 3
            EnText { objectName: "fondo-nombre"; width: parent.width; font.pixelSize: 17; font.weight: Font.Bold; text: root.wall ? root.wall.name : "" }
            EnTag { width: parent.width; font.pixelSize: 12; text: root.wall ? [root.wall.video ? "Video" : "Foto", root.wall.wide > 0 ? root.wall.wide + " × " + root.wall.tall : "", (root.at + 1) + " de " + root.list.length].filter(t => t).join("  ·  ") : "" }
        }
        Chip {
            objectName: "fondo-poner"
            readonly property bool up: root.wall !== null && root.wall.path === Walls.current
            anchors.right: parent.right
            y: 4
            height: 36
            enabled: !up && Walls.going === ""
            on: enabled
            text: Walls.going !== "" ? "Poniendo…" : up ? "Es el que tienes" : Walls.failed ? "No se pudo. Intentar otra vez" : "Poner este fondo"
            onChosen: root.put()
        }
    }
}
