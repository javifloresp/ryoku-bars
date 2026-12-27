import QtQuick
import shell.services as Ryoku
import Lithic

// A notice: two short beams that come together on the right and take their key.
// The ruler at the foot is its time, tick by tick; the pointer stops it, and at
// the end the key comes out and the beams part. The one who waits for you keeps
// its ruler whole.
Item {
    id: root
    // what Ryoku's column gives each card
    property var notification: null
    property real us: 1
    property int lifespanMs: 0
    property string position: "Right"
    property bool showImages: false

    readonly property real tall: Math.max(84, words.y + words.height + 28)
    implicitWidth: 400 * us
    implicitHeight: tall * us

    // the words stay on the window after the sender takes the notice back
    property var said: ({ id: -1, app: "", title: "", body: "", sign: "", waits: false, life: 0, buttons: [] })
    function read() {
        const n = root.notification;
        if (!n || root.leaving)
            return;
        const acts = Array.from(n.actions || []), waits = Notices.waits(n);
        // who waits for you may ask with several answers
        const named = acts.filter(a => a.identifier !== "default").slice(0, waits ? 6 : 2);
        root.said = {
            id: n.id, app: n.appName || "Aviso", title: plain(n.summary), body: plain(n.body), sign: Notices.sign(n), waits: waits, life: Notices.life(n),
            buttons: (named.length > 0 ? named.map(a => ({ key: a.identifier, text: a.text }))
                : acts.length > 0 ? [{ key: "default", text: waits ? "Ir" : "Abrir" }] : [])
                .concat([{ key: "", text: waits ? "Después" : "Quitar" }])
        };
        // the column places the next one with the height this one has now
        answers.forceLayout();
        words.forceLayout();
    }
    function plain(s) {
        return String(s || "").replace(/<[^>]*>/g, "").replace(/&lt;/g, "<").replace(/&gt;/g, ">").replace(/&quot;/g, "\"").replace(/&#39;|&apos;/g, "'").replace(/&amp;/g, "&").trim();
    }
    Connections {
        target: root.notification
        ignoreUnknownSignals: true
        function onSummaryChanged() { root.read(); }
        function onBodyChanged() { root.read(); }
        function onActionsChanged() { root.read(); }
    }

    property real spent: 0
    property real gone: 0
    property bool leaving: false
    property string after: ""
    readonly property bool over: Notices.held === said.id
    readonly property bool shining: !leaving && !over && said.life > 0
    // moved up while it was still coming in, a card is left half faded
    Timer {
        interval: 600
        running: true
        onTriggered: if (root.slot && !root.leaving) { root.slot.opacity = 1; root.slot.scale = 1; root.slot.x = 0; }
    }
    // a plain clock, so a notice ends even where nobody is drawing it
    Timer {
        readonly property int beat: 50
        interval: beat
        repeat: true
        running: root.shining
        onTriggered: {
            root.spent = Math.min(1, root.spent + beat / root.said.life);
            if (root.spent >= 1)
                root.leave(420, "");
        }
    }
    NumberAnimation {
        id: fall
        target: root
        property: "gone"
        to: 1
        easing.type: Easing.InOutCubic
        onFinished: root.finish()
    }
    property bool ended: false
    function finish() {
        if (root.ended)
            return;
        root.ended = true;
        const n = root.notification;
        if (root.after === "dismiss" && n)
            Ryoku.Notifs.dismiss(n);
        Notices.shut(n);
    }
    // the same for its way out, where no frame moves the beams
    Timer { interval: fall.duration + 300; running: root.leaving && !root.ended; onTriggered: root.finish() }
    function leave(time, after) {
        if (root.leaving)
            return;
        root.after = after;
        root.leaving = true;
        fall.duration = Prefs.ms(time);
        fall.start();
    }
    // a card that has just come or moved takes no press: you may have been
    // aiming at the one that was there
    property double moved: Date.now()
    Connections {
        target: root.slot
        function onYChanged() { root.moved = Date.now(); }
    }
    function press(key) {
        if (root.leaving || Date.now() - root.moved < 400)
            return;
        const act = key === "" || !root.notification ? null : Array.from(root.notification.actions || []).find(a => a.identifier === key);
        root.leave(act ? 300 : 400, key === "" && !root.said.waits ? "dismiss" : "");
        if (act)
            act.invoke();
    }

    Component.onCompleted: { root.read(); Notices.users += 1; }
    Component.onDestruction: {
        Notices.users -= 1;
        if (root.over)
            Notices.held = -1;
    }
    Connections {
        target: Notices
        function onRenewed(id) { if (id === root.said.id && !root.leaving) { root.read(); root.spent = 0; } }
        function onPushed(id) { if (id === root.said.id) root.leave(400, ""); }
    }
    Connections {
        target: Ryoku.Notifs
        // taken back by its sender, or closed from elsewhere
        function onPopupsChanged() { if (!root.leaving && !Ryoku.Notifs.popups.some(n => n && n.id === root.said.id)) root.leave(320, ""); }
    }

    readonly property Item slot: parent ? parent.parent : null
    Item {
        width: 400
        height: root.tall
        transformOrigin: Item.TopLeft
        scale: root.us

        // faded as one piece, with room at each side for the beams to part
        Item {
            x: -26
            width: 452
            height: root.tall
            opacity: 1 - Math.max(0, (root.gone - 0.45) / 0.55)
            layer.enabled: root.gone > 0.45
            Splice {
                id: slab
                property real enter: 0
                NumberAnimation on enter { from: 0; to: 1; duration: Prefs.ms(620); easing.type: Easing.OutCubic }
                x: 40
                width: 372
                height: root.tall
                alarm: root.said.waits
                joined: Math.min(enter, 1 - root.gone)

                block: Item {
                    x: 13
                    y: slab.mid - 11
                    width: 30
                    height: 30
                    Glyph { anchors.centerIn: parent; visible: root.said.sign !== "tsuba"; name: root.said.sign === "tsuba" ? "" : root.said.sign; size: 24; ink: root.said.waits ? Lithic.amber : Lithic.goldInk }
                    TsubaMark { anchors.centerIn: parent; visible: root.said.sign === "tsuba"; width: 26; height: 26 }
                }
                Column {
                    id: words
                    x: slab.clear
                    y: 13
                    width: 260
                    Tag { width: parent.width; font.pixelSize: 9; ink: Lithic.fg3; text: root.said.app + " · " + age.text }
                    // a question is read whole
                    Label { width: parent.width; topPadding: 4; typeRole: "body"; font.pixelSize: 15; font.weight: Font.DemiBold; ink: root.said.waits ? Lithic.amber : Lithic.fg; wrapMode: Text.Wrap; maximumLineCount: root.said.waits ? 4 : 1; elide: Text.ElideRight; text: root.said.title }
                    Label { width: parent.width; topPadding: 2; visible: text !== ""; typeRole: "detail"; wrapMode: Text.Wrap; maximumLineCount: root.said.waits ? 8 : 2; elide: Text.ElideRight; text: root.said.body }
                    Item { width: 1; height: 9 }
                    Flow {
                        id: answers
                        width: parent.width
                        spacing: 6
                        // a quiet one alone lines up with the words
                        leftPadding: root.said.buttons.length === 1 ? -13 : 0
                        Repeater {
                            model: root.said.buttons
                            Plaque { required property var modelData; objectName: "accion-" + modelData.key; small: true; kind: modelData.key === "" ? "quiet" : "plain"; text: modelData.text; onClicked: root.press(modelData.key) }
                        }
                    }
                }
                Gauge { x: slab.clear; y: root.tall - 9 - height; width: 264; height: 6; part: root.said.life > 0 ? 1 - root.spent : 1; ink: root.said.waits ? Lithic.amber : Lithic.gold }
                TapHandler {
                    acceptedButtons: Qt.LeftButton
                    gesturePolicy: TapHandler.DragThreshold
                    onTapped: point => { if (point.position.y < words.y + answers.y) root.press("default"); }
                }
                HoverHandler { onHoveredChanged: if (hovered) Notices.held = root.said.id; else if (root.over) Notices.held = -1 }
            }
        }
    }
    QtObject {
        id: age
        property int minutes: 0
        readonly property string text: minutes < 1 ? "ahora" : minutes < 60 ? minutes + " min" : Math.floor(minutes / 60) + " h"
    }
    Timer { interval: 60000; repeat: true; running: root.said.life === 0; onTriggered: age.minutes += 1 }
}
