import QtQuick

// A window of the frame. It is already drawn when it starts to move, and only
// slides from behind its side: left, right, top or bottom.
Item {
    id: root
    property string edge: "left"
    property bool shown: false
    property real wide: 360
    property real tall: 200
    property real border: 8
    // the middle of what opened it, along its side
    property real middle: height / 2
    property bool morph: false
    property real come: 0
    default property alias content: page.data
    readonly property Item box: box
    readonly property real r: Prefs.s.corner
    readonly property bool upright: edge === "left" || edge === "right"
    readonly property real low: height - border - tall
    readonly property real place: {
        const y = Math.max(border, Math.min(low, middle - tall / 2));
        return Math.round(y < border + r * 2 + 8 ? border : y > low - r * 2 - 8 ? low : y);
    }
    readonly property bool atTop: upright && place <= border
    readonly property bool atFoot: upright && place >= low - 0.5

    onShownChanged: {
        slide.stop();
        slide.to = shown ? 1 : 0;
        slide.duration = Prefs.ms(shown ? 420 : 200);
        slide.easing.bezierCurve = shown ? Prefs.arrive : Prefs.depart;
        slide.start();
    }
    NumberAnimation { id: slide; target: root; property: "come"; easing.type: Easing.BezierSpline }

    Rectangle {
        id: box
        visible: root.come > 0
        x: root.edge === "left" ? -width * (1 - root.come) : root.edge === "right" ? root.width - width * root.come : Math.round((root.width - width) / 2)
        y: root.upright ? root.place : root.edge === "top" ? -height * (1 - root.come) : root.height - height * root.come
        width: root.wide
        height: root.tall
        color: WkInk.ground
        topLeftRadius: root.edge === "left" || root.edge === "top" || root.atTop ? 0 : root.r
        topRightRadius: root.edge === "right" || root.edge === "top" || root.atTop ? 0 : root.r
        bottomLeftRadius: root.edge === "left" || root.edge === "bottom" || root.atFoot ? 0 : root.r
        bottomRightRadius: root.edge === "right" || root.edge === "bottom" || root.atFoot ? 0 : root.r
        Behavior on y { enabled: root.morph && root.upright; WkMove {} }
        Behavior on width { enabled: root.morph; WkMove {} }
        Behavior on height { enabled: root.morph; WkMove {} }
        // where it meets the frame
        WkCorner { visible: r > 0 && root.edge === "left"; x: root.atTop ? box.width : 0; y: root.atTop ? 0 : -r; rotation: root.atTop ? 0 : -90 }
        WkCorner { visible: r > 0 && root.edge === "left"; x: root.atFoot ? box.width : 0; y: root.atFoot ? box.height - r : box.height; rotation: root.atFoot ? -90 : 0 }
        WkCorner { visible: r > 0 && root.edge === "right"; x: root.atTop ? -r : box.width - r; y: root.atTop ? 0 : -r; rotation: root.atTop ? 90 : 180 }
        WkCorner { visible: r > 0 && root.edge === "right"; x: root.atFoot ? -r : box.width - r; y: root.atFoot ? box.height - r : box.height; rotation: root.atFoot ? 180 : 90 }
        WkCorner { visible: r > 0 && root.edge === "bottom"; x: -r; y: box.height - r; rotation: 180 }
        WkCorner { visible: r > 0 && root.edge === "bottom"; x: box.width; y: box.height - r; rotation: -90 }
        WkCorner { visible: r > 0 && root.edge === "top"; x: -r; rotation: 90 }
        WkCorner { visible: r > 0 && root.edge === "top"; x: box.width }
        Item { id: page; anchors.fill: parent; clip: root.morph }
    }
}
