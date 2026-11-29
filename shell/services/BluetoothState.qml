pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Bluetooth

// The Bluetooth adapter and what is connected to it. There is no Bluetooth
// item in the bar on a machine without an adapter.

Singleton {
    readonly property var adapter: Bluetooth.defaultAdapter
    readonly property bool present: adapter !== null
    readonly property bool powered: adapter?.enabled ?? false
    // Every device that is connected now
    readonly property var linked: (adapter?.devices?.values ?? []).filter(d => d.connected)
    readonly property bool connected: linked.length > 0

    function toggle(): void {
        if (adapter)
            adapter.enabled = !adapter.enabled;
    }
}
