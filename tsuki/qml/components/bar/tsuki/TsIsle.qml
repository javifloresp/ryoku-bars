import QtQuick

// An island: the dark pill that carries some modules.
Rectangle {
    default property alias content: row.data
    width: row.implicitWidth + 8
    height: 34
    radius: 17
    color: TsInk.ground
    Row { id: row; x: 4; anchors.verticalCenter: parent.verticalCenter; spacing: 1 }
}
