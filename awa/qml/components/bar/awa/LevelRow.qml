import QtQuick
import Lithic

// The level that has just changed.
Item {
    implicitWidth: 300
    implicitHeight: 38
    Glyph { x: 14; anchors.verticalCenter: parent.verticalCenter; name: Levels.icon; size: 19; filled: true; ink: Levels.off ? AwInk.fg3 : AwInk.sel }
    Item {
        x: 46
        width: parent.width - 46 - 78
        height: 6
        anchors.verticalCenter: parent.verticalCenter
        Rectangle { anchors.fill: parent; radius: 3; color: AwInk.lift }
        Rectangle {
            readonly property real part: Levels.off ? 0 : Math.max(0, Math.min(1, Levels.value / Levels.most))
            visible: width > 0
            width: part > 0 ? Math.max(6, parent.width * part) : 0
            height: 6
            radius: 3
            color: AwInk.sel
            Behavior on width { NumberAnimation { duration: Prefs.ms(110); easing.type: Easing.OutCubic } }
        }
    }
    AwText { anchors.right: parent.right; anchors.rightMargin: 16; anchors.verticalCenter: parent.verticalCenter; font.pixelSize: Levels.off ? 12 : 15; font.weight: Font.Bold; font.features: { "tnum": 1 }; text: Levels.off ? "Silencio" : Math.round(Levels.value * 100) + "%" }
}
