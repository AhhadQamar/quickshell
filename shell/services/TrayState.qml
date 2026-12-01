pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Services.SystemTray

// The system tray's apps, split into the few the bar shows as discs and the
// rest, which the tray tab lists. No visuals here.

Singleton {
    // Apps shown in the bar itself; the others fold into one "+N" disc
    readonly property int maxInline: 2
    // status 0 = Passive: the app asked to be hidden (udiskie does this when no drive is attached)
    readonly property var items: SystemTray.items.values.filter(i => i.status !== 0)
    readonly property int count: items.length
    readonly property var pinned: items.slice(0, maxInline)
    readonly property var rest: items.slice(maxInline)
    readonly property int extra: rest.length
}
