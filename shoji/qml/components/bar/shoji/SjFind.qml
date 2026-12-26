pragma Singleton
import QtQuick
import Quickshell

// Where the launcher and the bar meet: each bar signs in with its screen, and
// the launcher lends its engine while it is loaded.
Singleton {
    id: root
    property var engine: null
    property var boards: ({})
    // the bar's window left the search on its own (another window, a press outside)
    signal left(string screenName)
    // Enter on a row that closes, or Escape on an empty search
    signal dismissed()

    function sign(screenName, board) {
        const next = Object.assign({}, root.boards);
        if (board)
            next[screenName] = board;
        else
            delete next[screenName];
        root.boards = next;
    }
}
