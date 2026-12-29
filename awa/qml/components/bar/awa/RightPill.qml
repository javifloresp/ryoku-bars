import QtQuick

// Each sign opens its section of the island.
Pill {
    id: root
    // the open section, or nothing
    property string section: ""
    signal asked(string key)
    readonly property var signs: [
        { icon: "auto_awesome", key: "claude" }, { icon: "partly_cloudy_day", key: "home" }, { icon: "wifi", key: "net" },
        { icon: "bluetooth", key: "net" }, { icon: "volume_up", key: "center" }, { icon: "notifications", key: "notices" }]
    Repeater {
        model: root.signs
        AwKey {
            required property var modelData
            objectName: "seña-" + modelData.icon
            icon: modelData.icon
            open: root.section === modelData.key
            onActivated: root.asked(modelData.key)
        }
    }
}
