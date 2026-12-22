import QtQuick
import Lithic

// The upright rule between two groups, with a short stroke at each end.
Item {
    width: 11
    height: 22
    Rectangle { x: 5; width: 1; height: parent.height; color: Lithic.vein }
    Rectangle { x: 3; width: 5; height: 1; color: Lithic.fg3 }
    Rectangle { x: 3; y: parent.height - 1; width: 5; height: 1; color: Lithic.fg3 }
}
