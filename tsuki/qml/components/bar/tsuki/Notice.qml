import QtQuick
import shell.services as Ryoku
import Lithic

// A notice: a dark island on the right with a small hole in it. Its ring of
// light is the time it has left, the pointer holds it, and at the end the hole
// swallows the island. The one who waits for you keeps its ring whole.
Item {
    id: root
    // what Ryoku's column gives each card
    property var notification: null
    property real us: 1
    property int lifespanMs: 0
    property string position: "Right"
    property bool showImages: false

    readonly property real tall: Math.max(76, words.y + words.height + 14)
    implicitWidth: 400 * us
    implicitHeight: tall * us

    // the words stay on the island after the sender takes the notice back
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
        onFinished: {
            const n = root.notification;
            if (root.after === "dismiss" && n)
                Ryoku.Notifs.dismiss(n);
            Notices.swallowed(n);
        }
    }
    function leave(time, after) {
        if (root.leaving)
            return;
        root.after = after;
        root.leaving = true;
        fall.duration = Prefs.ms(time);
        fall.start();
    }
    // an island that has just come or moved takes no press: you may have been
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

        Rectangle {
            id: island
            // first it closes around the hole, then the hole closes too
            readonly property real shut: Math.min(1, root.gone / 0.65)
            readonly property real close: Math.max(0, (root.gone - 0.65) / 0.35)
            x: 14
            y: 11 * shut
            width: 372 - (372 - 54) * shut
            height: root.tall - (root.tall - 54) * shut
            radius: 27
            color: TsInk.ground
            clip: true
            scale: 1 - close
            transformOrigin: Item.TopLeft
            transform: Translate { x: 27 * island.close; y: 27 * island.close }

            TsRing {
                x: 27 - width / 2 + 8 * (1 - island.shut)
                y: 27 - height / 2 + 11 * (1 - island.shut)
                width: 62
                height: 62
                radius: 19
                turn: 0
                level: root.said.life > 0 ? 1 - root.spent : 1
                tint: root.said.waits ? TsInk.amber : TsInk.sel
                Glyph { anchors.centerIn: parent; visible: root.said.sign !== "tsuba"; name: root.said.sign === "tsuba" ? "" : root.said.sign; size: 18; ink: root.said.waits ? TsInk.amber : TsInk.fg }
                TsMark { anchors.centerIn: parent; visible: root.said.sign === "tsuba" }
            }
            Column {
                id: words
                x: 74
                y: 13
                width: 280
                opacity: 1 - Math.min(1, island.shut * 2)
                TsTag { width: parent.width; text: root.said.app + " · " + age.text }
                // a question is read whole
                TsText { width: parent.width; topPadding: 1; font.pixelSize: 15; font.weight: Font.DemiBold; wrapMode: Text.Wrap; maximumLineCount: root.said.waits ? 4 : 1; text: root.said.title; color: root.said.waits ? TsInk.amber : TsInk.fg }
                TsText { width: parent.width; topPadding: 2; visible: text !== ""; color: TsInk.fg2; wrapMode: Text.Wrap; maximumLineCount: root.said.waits ? 8 : 2; text: root.said.body }
                Item { width: 1; height: 9 }
                Flow {
                    id: answers
                    width: parent.width
                    spacing: 6
                    Repeater {
                        model: root.said.buttons
                        TsPress { required property var modelData; objectName: "accion-" + modelData.key; text: modelData.text; onClicked: root.press(modelData.key) }
                    }
                }
            }
            TapHandler {
                acceptedButtons: Qt.LeftButton
                gesturePolicy: TapHandler.DragThreshold
                onTapped: point => { if (point.position.y < words.y + answers.y) root.press("default"); }
            }
            HoverHandler { onHoveredChanged: if (hovered) Notices.held = root.said.id; else if (root.over) Notices.held = -1 }
        }
    }
    QtObject {
        id: age
        property int minutes: 0
        readonly property string text: minutes < 1 ? "ahora" : minutes < 60 ? minutes + " min" : Math.floor(minutes / 60) + " h"
    }
    Timer { interval: 60000; repeat: true; running: root.said.life === 0; onTriggered: age.minutes += 1 }
}
