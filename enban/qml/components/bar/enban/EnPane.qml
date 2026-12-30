import QtQuick

// A pane of the bar, for signs that go together.
Rectangle {
    default property alias content: row.data
    width: row.implicitWidth
    height: 30
    radius: 11
    color: EnInk.card
    Row { id: row }
}
