pragma Singleton
import QtQuick
import Quickshell

// User settings. Grows into the one place the Nix module writes to.
// It imports no other service, so nothing can depend on it in a circle.

Singleton {
    // Keep equal to "slots" in hypr/config/modules/monitors.lua
    readonly property int slotsPerMonitor: 10
    readonly property bool clock12h: true
}
