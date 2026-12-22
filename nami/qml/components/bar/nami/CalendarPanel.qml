import QtQuick
import Quickshell
import shell.services as Ryoku
import "WeatherGlyph.js" as WeatherGlyph

// The date: today in large type, the month (wheel or arrows to move), and the
// weather now and for the next days.
Item {
    id: root
    implicitWidth: 360
    implicitHeight: col.implicitHeight

    SystemClock { id: clock; precision: SystemClock.Minutes }

    property int shift: 0
    onVisibleChanged: if (visible) shift = 0

    readonly property date today: clock.date
    readonly property date month: new Date(today.getFullYear(), today.getMonth() + shift, 1)
    readonly property var cells: {
        const first = new Date(month.getFullYear(), month.getMonth(), 1);
        const lead = (first.getDay() + 6) % 7; // weeks start on Monday
        const days = new Date(month.getFullYear(), month.getMonth() + 1, 0).getDate();
        const out = [];
        for (let i = 0; i < lead; ++i) out.push(0);
        for (let d = 1; d <= days; ++d) out.push(d);
        while (out.length % 7 !== 0) out.push(0);
        return out;
    }
    function isToday(d) {
        return d > 0 && root.shift === 0 && d === root.today.getDate();
    }
    function symbolName(icon) {
        const name = String(icon || "wx-unknown");
        return name.indexOf("wx-") === 0 ? "weather-" + name.slice(3) : name;
    }

    Column {
        id: col
        width: parent.width
        spacing: 12

        Column {
            spacing: 0
            Text {
                text: Qt.formatDate(root.today, "dddd")
                color: Ryoku.Theme.primary
                font.family: Ryoku.Theme.fontPrimary
                font.pixelSize: 13
                font.weight: Font.DemiBold
                font.capitalization: Font.Capitalize
            }
            Text {
                text: Qt.formatDate(root.today, "d 'de' MMMM")
                color: Ryoku.Theme.onSurface
                font.family: Ryoku.Theme.fontPrimary
                font.pixelSize: 26
                font.weight: Font.DemiBold
            }
        }

        // month header
        Row {
            width: parent.width
            Text {
                anchors.verticalCenter: parent.verticalCenter
                width: parent.width - 72
                text: Qt.formatDate(root.month, "MMMM yyyy")
                color: Ryoku.Theme.onSurface
                font.family: Ryoku.Theme.fontPrimary
                font.pixelSize: 14
                font.weight: Font.DemiBold
                font.capitalization: Font.Capitalize
            }
            Repeater {
                model: [{ i: "chevron_left", d: -1 }, { i: "chevron_right", d: 1 }]
                Item {
                    id: nav
                    required property var modelData
                    width: 36
                    height: 30
                    StateLayer { anchors.fill: parent; hovered: nh.hovered; pressed: nt.pressed }
                    Glyph { anchors.centerIn: parent; text: nav.modelData.i; size: 20 }
                    HoverHandler { id: nh; cursorShape: Qt.PointingHandCursor }
                    TapHandler { id: nt; onTapped: root.shift += nav.modelData.d }
                }
            }
        }

        Grid {
            id: grid
            width: parent.width
            columns: 7
            readonly property real cell: width / 7

            WheelHandler {
                acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
                onWheel: event => root.shift += event.angleDelta.y > 0 ? -1 : 1
            }

            Repeater {
                model: ["L", "M", "M", "J", "V", "S", "D"]
                Text {
                    required property string modelData
                    width: grid.cell
                    height: 26
                    horizontalAlignment: Text.AlignHCenter
                    verticalAlignment: Text.AlignVCenter
                    text: modelData
                    color: Ryoku.Theme.onSurfaceVariant
                    font.family: Ryoku.Theme.fontPrimary
                    font.pixelSize: 11
                    font.weight: Font.DemiBold
                }
            }
            Repeater {
                model: root.cells
                Item {
                    id: day
                    required property int modelData
                    width: grid.cell
                    height: 36
                    Rectangle {
                        anchors.centerIn: parent
                        width: 32
                        height: 32
                        radius: 16
                        visible: root.isToday(day.modelData)
                        color: Ryoku.Theme.primary
                    }
                    Text {
                        anchors.centerIn: parent
                        visible: day.modelData > 0
                        text: day.modelData
                        color: root.isToday(day.modelData) ? Ryoku.Theme.onPrimary : Ryoku.Theme.onSurface
                        font.family: Ryoku.Theme.fontPrimary
                        font.pixelSize: 13
                        font.weight: root.isToday(day.modelData) ? Font.Bold : Font.Normal
                    }
                }
            }
        }

        // weather
        Rectangle {
            width: parent.width
            height: weather.implicitHeight + 24
            radius: 16
            color: Prefs.card
            visible: Ryoku.Weather.available

            Column {
                id: weather
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.margins: 14
                anchors.verticalCenter: parent.verticalCenter
                spacing: 10

                Row {
                    spacing: 12
                    Glyph {
                        anchors.verticalCenter: parent.verticalCenter
                        text: WeatherGlyph.name(Ryoku.Weather.current ? Ryoku.Weather.current.icon : "")
                        size: 36
                        filled: true
                        color: Ryoku.Theme.primary
                    }
                    Column {
                        anchors.verticalCenter: parent.verticalCenter
                        Text {
                            text: Ryoku.Weather.temp
                            color: Ryoku.Theme.onSurface
                            font.family: Ryoku.Theme.fontPrimary
                            font.pixelSize: 22
                            font.weight: Font.DemiBold
                        }
                        Text {
                            text: Ryoku.Weather.conditionText
                            color: Ryoku.Theme.onSurfaceVariant
                            font.family: Ryoku.Theme.fontPrimary
                            font.pixelSize: 12
                        }
                    }
                }

                Row {
                    width: parent.width
                    Repeater {
                        model: Ryoku.Weather.daily.slice(0, 5)
                        Column {
                            id: wd
                            required property var modelData
                            width: weather.width / 5
                            spacing: 2
                            Text {
                                anchors.horizontalCenter: parent.horizontalCenter
                                text: String(wd.modelData.weekday || wd.modelData.day || "")
                                color: Ryoku.Theme.onSurfaceVariant
                                font.family: Ryoku.Theme.fontPrimary
                                font.pixelSize: 11
                            }
                            Glyph {
                                anchors.horizontalCenter: parent.horizontalCenter
                                text: WeatherGlyph.name(wd.modelData.icon)
                                size: 20
                                filled: true
                                color: Ryoku.Theme.onSurfaceVariant
                            }
                            Text {
                                anchors.horizontalCenter: parent.horizontalCenter
                                text: String(wd.modelData.high !== undefined ? wd.modelData.high : wd.modelData.hi || "")
                                    + " / " + String(wd.modelData.low !== undefined ? wd.modelData.low : wd.modelData.lo || "")
                                color: Ryoku.Theme.onSurface
                                font.family: Ryoku.Theme.fontPrimary
                                font.pixelSize: 11
                            }
                        }
                    }
                }
            }
        }
    }
}
