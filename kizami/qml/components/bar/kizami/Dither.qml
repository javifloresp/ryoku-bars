import QtQuick
import Lithic

// A cover set as a 1-bit ordered dither in the ink, like Ryoku's plates. It is
// drawn once per cover; the real picture shows through while `developed`.
Item {
    id: root
    property string source: ""
    property int cells: 48
    property bool developed: false
    readonly property var bayer: [0, 8, 2, 10, 12, 4, 14, 6, 3, 11, 1, 9, 15, 7, 13, 5]

    Image {
        id: small
        visible: false
        source: root.source
        sourceSize: Qt.size(root.cells, root.cells)
        fillMode: Image.PreserveAspectCrop
        width: root.cells
        height: root.cells
        asynchronous: true
        onStatusChanged: if (status === Image.Ready) grabber.restart(); else if (status !== Image.Loading) plate.requestPaint()
    }
    // the picture can only be read back from a canvas that loaded it itself
    Timer {
        id: grabber
        interval: 0
        onTriggered: plate.isImageLoaded(root.source) ? plate.requestPaint() : plate.loadImage(root.source)
    }
    Canvas {
        id: plate
        width: root.cells
        height: root.cells
        scale: root.width / root.cells
        transformOrigin: Item.TopLeft
        smooth: false
        renderStrategy: Canvas.Immediate
        onImageLoaded: requestPaint()
        onPaint: {
            const ctx = getContext("2d"), n = root.cells;
            ctx.clearRect(0, 0, n, n);
            if (root.source === "" || !isImageLoaded(root.source))
                return;
            const ratio = small.implicitWidth / Math.max(1, small.implicitHeight);
            const w = ratio > 1 ? n * ratio : n, h = ratio > 1 ? n : n / ratio;
            ctx.drawImage(root.source, (n - w) / 2, (n - h) / 2, w, h);
            const shot = ctx.getImageData(0, 0, n, n), px = shot.data, light = [];
            let low = 255, high = 0;
            for (let i = 0; i < n * n; ++i) {
                const v = 0.3 * px[i * 4] + 0.59 * px[i * 4 + 1] + 0.11 * px[i * 4 + 2];
                light.push(v);
                low = Math.min(low, v);
                high = Math.max(high, v);
            }
            ctx.clearRect(0, 0, n, n);
            ctx.fillStyle = String(Lithic.fg2);
            for (let i = 0; i < n * n; ++i) {
                const x = i % n, y = Math.floor(i / n);
                if ((light[i] - low) / Math.max(1, high - low) > (root.bayer[(y % 4) * 4 + x % 4] + 0.5) / 16)
                    ctx.fillRect(x, y, 1, 1);
            }
        }
        Connections {
            target: Lithic
            function onFg2Changed() { plate.requestPaint(); }
        }
    }
    onSourceChanged: plate.requestPaint()

    Image {
        anchors.fill: parent
        source: root.source
        sourceSize: Qt.size(root.width * 2, root.height * 2)
        fillMode: Image.PreserveAspectCrop
        asynchronous: true
        visible: opacity > 0
        opacity: root.developed ? 1 : 0
        Behavior on opacity { NumberAnimation { duration: Prefs.ms(240); easing.type: Easing.OutCubic } }
    }
    Glyph {
        anchors.centerIn: parent
        visible: root.source === ""
        name: "music_note"
        size: Math.round(root.width * 0.5)
        ink: Lithic.fg3
    }
}
