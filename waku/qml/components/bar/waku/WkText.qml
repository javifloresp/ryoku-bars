import QtQuick

Text {
    property bool quiet: false
    color: quiet ? WkInk.fg3 : WkInk.fg
    font.family: WkInk.sans
    font.pixelSize: 13
    textFormat: Text.PlainText
    elide: Text.ElideRight
}
