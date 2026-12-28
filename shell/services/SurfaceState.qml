pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Hyprland

// Which surface is open, and on which screen. Every IPC call, bar chip and key
// goes through here; the host only reads it.

Singleton {
    id: root

    // Add a name here when you add surfaces/<name>/<Name>Surface.qml
    // (tools/arch-lint.py checks the two stay in step).
    readonly property var available: ["downloads", "volume", "tray", "launcher", "power", "notifications", "wallpaper", "bluetooth", "network", "music", "clipboard", "clock", "calendar", "screentime", "nightlight", "inbox", "polkit", "updater", "quick"]

    property string current: ""
    property string screenName: ""
    // Where a tab hangs: the x of the bar item that opened it (-1 = no preference)
    property real anchorX: -1
    // How far the bell's centre is from the bar's right end (toasts and the centre hang there)
    property real bellInset: 0
    // The same for other panels opened without a chip being clicked (a key, quick settings):
    // { name: how far from the right end to hang }
    property var insets: ({})
    // A word for the surface that opens (the clock reads it as the view to show), then cleared
    property string hint: ""
    readonly property bool isOpen: current !== ""
    readonly property string focusedScreen: Hyprland.focusedMonitor ? Hyprland.focusedMonitor.name : ""

    function openAt(name: string, x: real): void {
        if (available.indexOf(name) < 0)
            return;
        screenName = focusedScreen;
        anchorX = x;
        current = name;
    }

    function open(name: string): void {
        openAt(name, -1);
    }

    function close(): void {
        if (current !== "")
            console.log("SurfaceState: closing '" + current + "'");
        current = "";
    }

    function toggleAt(name: string, x: real): void {
        if (current === name)
            close();
        else
            openAt(name, x);
    }

    function toggle(name: string): void {
        toggleAt(name, -1);
    }
}
