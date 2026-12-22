import QtQuick
import shell.services as Ryoku

// Notifications: the history, newest first. Click one to act on it, the x to
// dismiss it; clear all and do-not-disturb in the header.
Item {
    id: root
    implicitWidth: 400
    implicitHeight: col.implicitHeight

    onVisibleChanged: if (visible) Ryoku.Notifs.markSeen(Date.now())

    Column {
        id: col
        width: parent.width
        spacing: 10

        Row {
            width: parent.width
            spacing: 4
            Text {
                anchors.verticalCenter: parent.verticalCenter
                width: parent.width - dndBtn.width - clearBtn.width - 8
                text: "Notificaciones"
                color: Ryoku.Theme.onSurface
                font.family: Ryoku.Theme.fontPrimary
                font.pixelSize: 16
                font.weight: Font.DemiBold
            }
            Item {
                id: dndBtn
                width: 34
                height: 34
                StateLayer { anchors.fill: parent; hovered: dh.hovered; pressed: dt.pressed }
                Glyph {
                    anchors.centerIn: parent
                    text: Ryoku.Toggles.dnd ? "notifications_off" : "notifications"
                    size: 19
                    filled: Ryoku.Toggles.dnd
                    color: Ryoku.Toggles.dnd ? Ryoku.Theme.primary : Ryoku.Theme.onSurface
                }
                HoverHandler { id: dh; cursorShape: Qt.PointingHandCursor }
                TapHandler { id: dt; onTapped: Ryoku.Toggles.toggleDnd() }
            }
            Item {
                id: clearBtn
                width: 34
                height: 34
                StateLayer { anchors.fill: parent; hovered: ch.hovered; pressed: ct.pressed }
                Glyph { anchors.centerIn: parent; text: "clear_all"; size: 20 }
                HoverHandler { id: ch; cursorShape: Qt.PointingHandCursor }
                TapHandler { id: ct; onTapped: Ryoku.Notifs.clearAll() }
            }
        }

        Text {
            visible: Ryoku.Notifs.history.length === 0
            width: parent.width
            height: 80
            horizontalAlignment: Text.AlignHCenter
            verticalAlignment: Text.AlignVCenter
            text: "Todo al día"
            color: Ryoku.Theme.onSurfaceVariant
            font.family: Ryoku.Theme.fontPrimary
            font.pixelSize: 13
        }

        ListView {
            id: list
            width: parent.width
            height: Math.min(contentHeight, 460)
            visible: count > 0
            clip: true
            spacing: 8
            model: Ryoku.Notifs.history
            boundsBehavior: Flickable.StopAtBounds

            add: Transition {
                NumberAnimation { property: "opacity"; from: 0; to: 1; duration: Motion.effectsMs }
            }
            displaced: Transition {
                NumberAnimation {
                    property: "y"
                    duration: Motion.spatialFastMs
                    easing.type: Easing.BezierSpline
                    easing.bezierCurve: Motion.spatialFast
                }
            }

            delegate: Rectangle {
                id: card
                required property var modelData
                width: list.width
                height: body.implicitHeight + 24
                radius: 16
                color: Prefs.card

                StateLayer {
                    anchors.fill: parent
                    radius: parent.radius
                    hovered: nh.hovered
                    pressed: nt.pressed
                }

                Row {
                    id: body
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.margins: 12
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 10

                    Image {
                        width: 28
                        height: 28
                        source: card.modelData.image || (card.modelData.appIcon
                            ? Ryoku.Icons.path(card.modelData.appIcon, false) : "")
                        sourceSize: Qt.size(56, 56)
                        fillMode: Image.PreserveAspectFit
                    }
                    Column {
                        width: parent.width - 28 - 10 - 26
                        spacing: 2
                        Row {
                            width: parent.width
                            Text {
                                width: parent.width - time.implicitWidth
                                elide: Text.ElideRight
                                text: card.modelData.appName || ""
                                color: Ryoku.Theme.onSurfaceVariant
                                font.family: Ryoku.Theme.fontPrimary
                                font.pixelSize: 11
                            }
                            Text {
                                id: time
                                text: Ryoku.Notifs.timeLabel(card.modelData)
                                color: Ryoku.Theme.outline
                                font.family: Ryoku.Theme.fontPrimary
                                font.pixelSize: 11
                            }
                        }
                        Text {
                            width: parent.width
                            elide: Text.ElideRight
                            text: card.modelData.summary || ""
                            color: Ryoku.Theme.onSurface
                            font.family: Ryoku.Theme.fontPrimary
                            font.pixelSize: 13
                            font.weight: Font.DemiBold
                        }
                        Text {
                            width: parent.width
                            visible: text.length > 0
                            wrapMode: Text.Wrap
                            maximumLineCount: 3
                            elide: Text.ElideRight
                            textFormat: Text.PlainText
                            text: String(card.modelData.body || "").replace(/<[^>]*>/g, "")
                            color: Ryoku.Theme.onSurfaceVariant
                            font.family: Ryoku.Theme.fontPrimary
                            font.pixelSize: 12
                        }
                    }
                    Item {
                        width: 26
                        height: 26
                        StateLayer { anchors.fill: parent; hovered: xh.hovered; pressed: xt.pressed }
                        Glyph { anchors.centerIn: parent; text: "close"; size: 16 }
                        HoverHandler { id: xh; cursorShape: Qt.PointingHandCursor }
                        TapHandler { id: xt; onTapped: Ryoku.Notifs.dismiss(card.modelData) }
                    }
                }

                HoverHandler { id: nh }
                TapHandler {
                    id: nt
                    onTapped: {
                        const acts = card.modelData.actions || [];
                        const def = acts.find(a => a.identifier === "default");
                        if (def) def.invoke();
                    }
                }
            }
        }
    }
}
