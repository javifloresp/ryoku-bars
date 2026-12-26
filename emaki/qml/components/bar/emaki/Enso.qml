import QtQuick
import "enso.js" as Stroke

Image {
    source: Stroke.svg(String(EmInk.ink))
    sourceSize: Qt.size(width * 2, height * 2)
    smooth: true
}
