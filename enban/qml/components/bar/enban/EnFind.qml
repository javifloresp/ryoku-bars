pragma Singleton
import QtQuick
import Quickshell

// Where the launcher tells the bar that it comes up, so that nothing stays open
// under it.
Singleton {
    signal opened(string screenName)
}
