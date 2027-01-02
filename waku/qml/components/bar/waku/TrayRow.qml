import QtQuick
import shell.services as Ryoku

// The app tray: left click acts, right click opens the app's menu.
Column {
    id: root
    spacing: 2

    Repeater {
        model: Ryoku.Tray.items

        Item {
            id: item
            required property var modelData
            width: 36
            height: 30

            Rectangle {
                anchors.fill: parent
                radius: 6
                color: WkInk.field
                opacity: th.hovered ? 1 : 0
            }
            Image {
                anchors.centerIn: parent
                width: 18
                height: 18
                source: item.modelData.iconPath
                    ? "file://" + item.modelData.iconPath
                    : Ryoku.Icons.path(item.modelData.iconName || "", true)
                sourceSize: Qt.size(48, 48)
                fillMode: Image.PreserveAspectFit
                smooth: true
            }
            HoverHandler { id: th; cursorShape: Qt.PointingHandCursor }
            TapHandler {
                id: left
                acceptedButtons: Qt.LeftButton
                onTapped: (point) => {
                    const p = item.mapToGlobal(point.position.x, point.position.y);
                    Ryoku.Tray.activate(item.modelData.service, Math.round(p.x), Math.round(p.y));
                }
            }
            TapHandler {
                id: right
                acceptedButtons: Qt.RightButton
                onTapped: (point) => {
                    const p = item.mapToGlobal(point.position.x, point.position.y);
                    Ryoku.Tray.contextMenu(item.modelData.service, Math.round(p.x), Math.round(p.y));
                }
            }
        }
    }
}
