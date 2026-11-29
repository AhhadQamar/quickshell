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
    readonly property var available: ["downloads"]

    property string current: ""
    property string screenName: ""
    readonly property bool isOpen: current !== ""
    readonly property string focusedScreen: Hyprland.focusedMonitor ? Hyprland.focusedMonitor.name : ""

    function open(name: string): void {
        if (available.indexOf(name) < 0)
            return;
        screenName = focusedScreen;
        current = name;
    }

    function close(): void {
        current = "";
    }

    function toggle(name: string): void {
        if (current === name)
            close();
        else
            open(name);
    }
}
