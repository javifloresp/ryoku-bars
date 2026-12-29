import QtQuick

// One of the loose pieces at the top. Its surface already has room for it to grow.
Rectangle {
    default property alias content: row.data
    width: row.implicitWidth + 12
    height: Prefs.s.pillHeight
    radius: height / 2
    color: AwInk.ground
    Row { id: row; anchors.centerIn: parent; spacing: 2 }
}
