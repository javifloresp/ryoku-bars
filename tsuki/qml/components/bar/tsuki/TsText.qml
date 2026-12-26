import QtQuick

Text {
    property bool quiet: false
    color: quiet ? TsInk.fg3 : TsInk.fg
    font.family: TsInk.sans
    font.pixelSize: 13
    textFormat: Text.PlainText
    elide: Text.ElideRight
}
