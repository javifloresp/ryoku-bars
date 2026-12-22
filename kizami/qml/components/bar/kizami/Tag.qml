import QtQuick
import Lithic

// A small printed label: mono, spaced capitals.
Text {
    property color ink: Lithic.fg3
    color: ink
    font.family: Lithic.font.mono
    font.pixelSize: 8
    font.letterSpacing: 0.9
    font.capitalization: Font.AllUppercase
    renderType: Text.NativeRendering
    textFormat: Text.PlainText
    elide: Text.ElideRight
}
