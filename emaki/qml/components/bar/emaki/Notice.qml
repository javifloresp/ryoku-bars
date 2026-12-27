import QtQuick
import shell.services as Ryoku

// A notice: a sheet that comes down on the right. Its lower edge burns for as
// long as it has left, the pointer holds the fire, and at the end the whole
// sheet goes. The one who waits for you has the red seal and does not burn.
Item {
    id: root
    // what Ryoku's column gives each card
    property var notification: null
    property real us: 1
    property int lifespanMs: 0
    property string position: "Right"
    property bool showImages: false

    readonly property real tail: 30
    readonly property real tall: words.y + words.height + 16
    readonly property real full: tall + tail
    implicitWidth: 400 * us
    implicitHeight: (full + 10) * us

    // the words stay on the sheet after the sender takes the notice back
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
        // the column places the next sheet with the height this one has now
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

    property real come: 0
    property real spent: 0
    property real gone: 0
    property bool leaving: false
    property string after: ""
    readonly property bool over: Notices.held === said.id
    readonly property bool burning: come === 1 && !leaving && !over && said.life > 0
    readonly property real front: leaving
        ? (full - spent * tail) * (1 - Math.pow(gone, 1.4)) - 40 * gone
        : come * (full + (said.life > 0 ? 8 : 34)) - spent * tail

    NumberAnimation on come { from: 0; to: 1; duration: Prefs.ms(500); easing.type: Easing.OutCubic }
    // moved up while it was still coming in, a card is left half faded
    Timer {
        interval: 600
        running: true
        onTriggered: if (root.slot && !root.leaving) { root.slot.opacity = 1; root.slot.scale = 1; root.slot.x = 0; }
    }
    // a plain clock, so a notice ends even where nobody is drawing it
    Timer {
        readonly property int beat: fire.calm ? 100 : 33
        interval: beat
        repeat: true
        running: root.burning
        onTriggered: {
            root.spent = Math.min(1, root.spent + beat / root.said.life);
            if (root.spent >= 1)
                root.leave(750, "");
        }
    }
    NumberAnimation {
        id: burnOut
        target: root
        property: "gone"
        to: 1
        onFinished: {
            const n = root.notification;
            if (root.after === "dismiss" && n)
                Ryoku.Notifs.dismiss(n);
            Notices.burnt(n);
        }
    }
    function leave(time, after) {
        if (root.leaving)
            return;
        root.after = after;
        root.leaving = true;
        burnOut.duration = Prefs.ms(time);
        burnOut.start();
    }
    // a sheet that has just come or moved takes no press: you may have been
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
        root.leave(act ? 340 : 480, key === "" && !root.said.waits ? "dismiss" : "");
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
        function onPushed(id) { if (id === root.said.id) root.leave(480, ""); }
    }
    Connections {
        target: Ryoku.Notifs
        // taken back by its sender, or closed from elsewhere
        function onPopupsChanged() { if (!root.leaving && !Ryoku.Notifs.popups.some(n => n && n.id === root.said.id)) root.leave(320, ""); }
    }

    // Ryoku's column slides its cards in from the side and flicks them out.
    // Paper falls and burns where it is, so the sheet undoes that movement.
    readonly property Item slot: parent ? parent.parent : null
    Item {
        width: root.width
        height: root.height
        transformOrigin: root.slot ? root.slot.transformOrigin : Item.TopRight
        scale: root.slot && root.slot.scale > 0 ? 1 / root.slot.scale : 1
        x: root.slot ? -root.slot.x * scale : 0

        Item {
            width: 400
            height: root.full + 10
            transformOrigin: Item.TopLeft
            scale: root.us

            Burn {
                id: fire
                x: 0
                y: -16
                width: 416
                height: root.full + 40
                sheet: Qt.rect(14, 18, 372, root.full - 2)
                front: 18 + root.front
                hot: root.said.life === 0 && !root.leaving ? 0 : root.over && !root.leaving ? 0.15 : 1
                moving: root.come < 1 || root.leaving || root.burning
            }
            Item {
                x: 14
                y: 6
                width: 372
                height: Math.max(0, Math.min(root.tall, root.front - 6))
                clip: true

                EmKanji { x: 24; y: 15; visible: !root.said.waits; font.pixelSize: 27; text: root.said.sign }
                Rectangle {
                    x: 21; y: 17; width: 33; height: 33; radius: 3
                    visible: root.said.waits
                    color: "transparent"
                    border { width: 1.5; color: EmInk.seal }
                    EmKanji { anchors.centerIn: parent; font.pixelSize: 20; color: EmInk.seal; text: root.said.sign }
                }
                Column {
                    id: words
                    x: 70
                    y: 17
                    width: 280
                    EmTag { width: parent.width; height: 13; text: root.said.app + " · " + age.text }
                    // a question is read whole
                    EmText { width: parent.width; topPadding: 2; font.pixelSize: 16; wrapMode: Text.Wrap; maximumLineCount: root.said.waits ? 4 : 1; text: root.said.title; color: root.said.waits ? EmInk.alarm : EmInk.ink }
                    EmText { width: parent.width; topPadding: 1; visible: text !== ""; quiet: true; wrapMode: Text.Wrap; maximumLineCount: root.said.waits ? 8 : 2; text: root.said.body }
                    Item { width: 1; height: 7 }
                    Flow {
                        id: answers
                        width: parent.width
                        spacing: 18
                        Repeater {
                            model: root.said.buttons
                            EmPress { required property var modelData; objectName: "accion-" + modelData.key; text: modelData.text; onClicked: root.press(modelData.key) }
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
    }
    QtObject {
        id: age
        property int minutes: 0
        readonly property string text: minutes < 1 ? "ahora" : minutes < 60 ? minutes + " min" : Math.floor(minutes / 60) + " h"
    }
    Timer { interval: 60000; repeat: true; running: root.said.life === 0; onTriggered: age.minutes += 1 }
}
