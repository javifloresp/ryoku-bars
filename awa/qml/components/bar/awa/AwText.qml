import QtQuick

Text {
    property bool quiet: false
    color: quiet ? AwInk.fg3 : AwInk.fg
    font.family: AwInk.sans
    font.pixelSize: 13
    textFormat: Text.PlainText
    elide: Text.ElideRight
}
