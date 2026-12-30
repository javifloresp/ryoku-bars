import QtQuick

Text {
    property bool quiet: false
    color: quiet ? EnInk.fg3 : EnInk.fg
    font.family: EnInk.sans
    font.pixelSize: 13
    textFormat: Text.PlainText
    elide: Text.ElideRight
}
