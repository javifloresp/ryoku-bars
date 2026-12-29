import QtQuick

Pill {
    id: root
    property string screenName: ""
    property alias room: spaces.room
    Spaces { id: spaces; screenName: root.screenName }
}
