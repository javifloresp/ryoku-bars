pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Asked from outside: ryoku-shell ipc call waku panel calendar
Singleton {
    id: root
    signal panelAsked(string key)

    // the colours of now as a theme that Slack can import: ground, one it no longer
    // uses, chosen, its text, under the pointer, text, who is here, mentions, and
    // the top bar with its text
    function slackTheme() {
        const hex = c => "#" + [c.r, c.g, c.b].map(v => Math.round(v * 255).toString(16).padStart(2, "0")).join("").toUpperCase();
        return [WkInk.ground, "#F8F8FA", WkInk.sel, WkInk.inkOnSel, WkInk.field, WkInk.fg, WkInk.sel, WkInk.amber, WkInk.ground, WkInk.fg]
            .map(c => typeof c === "string" ? c : hex(c)).join(",");
    }
    function copySlack() {
        Quickshell.execDetached(["wl-copy", root.slackTheme()]);
        Quickshell.execDetached(["notify-send", "-a", "Waku", "Tema de Slack copiado", "En Slack: Preferencias, Appearance, Custom theme, Import theme. Pega y dale Apply."]);
    }
    IpcHandler {
        target: "waku"
        // calendar, sound, net, bt, notifs, power, ai, tsuba, center, music, dash, perf or weather; again to close it
        function panel(key: string): void { root.panelAsked(key); }
        function slack(): void { root.copySlack(); }
    }
}
