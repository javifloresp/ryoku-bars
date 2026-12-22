import QtQuick
import shell.services as Ryoku

// A Material Symbols icon by name.
Text {
    property real size: 16
    property bool filled: false

    font.family: "Material Symbols Rounded"
    font.pixelSize: size
    font.variableAxes: ({ "FILL": filled ? 1 : 0, "wght": 400, "opsz": 20 })
    color: Ryoku.Theme.onSurface
    verticalAlignment: Text.AlignVCenter
    horizontalAlignment: Text.AlignHCenter
    renderType: Text.NativeRendering
}
