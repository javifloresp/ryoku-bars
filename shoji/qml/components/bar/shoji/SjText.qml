import QtQuick

Text {
    property bool quiet: false
    color: quiet ? SjInk.fg3 : SjInk.fg
    font.family: SjInk.sans
    font.pixelSize: 13
    textFormat: Text.PlainText
    elide: Text.ElideRight
}
