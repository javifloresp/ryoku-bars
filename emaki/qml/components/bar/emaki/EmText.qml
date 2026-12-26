import QtQuick

Text {
    property bool quiet: false
    color: quiet ? EmInk.soft : EmInk.ink
    font.family: EmInk.mincho
    font.pixelSize: 13
    textFormat: Text.PlainText
    elide: Text.ElideRight
}
