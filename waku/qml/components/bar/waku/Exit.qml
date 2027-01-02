import QtQuick
import shell.services as Ryoku
import Lithic

// Leaving, as a column of signs on the right side. What closes your work asks
// for a second press.
Item {
    id: root
    property string popup: ""
    property bool shown: false
    property string sure: ""
    readonly property Item box: sheet.box
    signal opened()
    width: 120
    onShownChanged: sure = ""
    Timer { interval: 4000; running: root.sure !== ""; onTriggered: root.sure = "" }
    function toggle() {
        if (root.popup !== "" && !gone.running) {
            root.close();
            return;
        }
        gone.stop();
        root.opened();
        root.popup = "power";
        ready.restart();
    }
    function close() {
        if (root.popup === "" || gone.running)
            return;
        ready.stop();
        root.shown = false;
        gone.restart();
    }
    Timer { id: ready; interval: 24; onTriggered: root.shown = true }
    Timer { id: gone; interval: Prefs.ms(200) + 30; onTriggered: root.popup = "" }
    Sheet {
        id: sheet
        width: parent.width - Prefs.s.border
        height: parent.height
        edge: "right"
        border: Prefs.s.border
        shown: root.shown
        wide: 92
        tall: column.implicitHeight + 28
        Column {
            id: column
            x: 14
            y: 14
            spacing: 10
            Repeater {
                model: [{ id: "lock", icon: "lock", name: "Bloquear" }, { id: "suspend", icon: "bedtime", name: "Suspender" }, { id: "logout", icon: "logout", name: "Salir", asks: true }, { id: "reboot", icon: "restart_alt", name: "Reiniciar", asks: true }, { id: "shutdown", icon: "power_settings_new", name: "Apagar", asks: true }]
                Rectangle {
                    id: one
                    required property var modelData
                    readonly property bool alarm: root.sure === modelData.id
                    objectName: modelData.id
                    width: 64
                    height: 64
                    radius: 16
                    color: alarm ? WkInk.amber : hover.hovered ? WkInk.lift : WkInk.field
                    Behavior on color { ColorAnimation { duration: Prefs.ms(140) } }
                    Glyph { y: 11; anchors.horizontalCenter: parent.horizontalCenter; name: one.modelData.icon; size: 24; ink: one.alarm ? WkInk.inkOnSel : WkInk.fg }
                    WkText { y: 41; width: parent.width; horizontalAlignment: Text.AlignHCenter; font.pixelSize: 10; color: one.alarm ? WkInk.inkOnSel : WkInk.fg2; text: one.alarm ? "¿Seguro?" : one.modelData.name }
                    HoverHandler { id: hover; cursorShape: Qt.PointingHandCursor }
                    TapHandler {
                        gesturePolicy: TapHandler.ReleaseWithinBounds
                        onTapped: {
                            if (one.modelData.asks && !one.alarm) {
                                root.sure = one.modelData.id;
                                return;
                            }
                            root.close();
                            Ryoku.SessionActions.run(one.modelData.id);
                        }
                    }
                }
            }
        }
    }
}
