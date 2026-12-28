// The status cluster on the right of the bar, the dial in miniature: a row of
// small glass discs (updates, CPU, bell, volume, Bluetooth, network, battery)
// with a short hairline ruler curving over them.
//
// The disc under the pointer is the "selected" one: it takes the accent, opens
// into a label, and the ruler's 2px accent marker glides over to stand above it
// while the ticks beside it rise like a magnifier. Off the cluster the marker
// fades and the ruler rests. Each disc is its own file (*Item.qml) and reads
// what it shows from services/.

import QtQuick
import qs.core
import qs.components
import qs.services

Item {
    id: root

    // Room between the cluster's ends and the first / last disc
    readonly property int padding: Tokens.spaceLg

    implicitHeight: Tokens.barH
    implicitWidth: row.implicitWidth + padding * 2

    // Every disc, left to right. `lit` is the one under the pointer (null when
    // none is): reading `selected` inside the loop makes this re-run on change.
    readonly property var stops: [updateItem, cpuItem, bellItem, volumeItem, btItem, netItem, batteryItem]
    readonly property Item lit: {
        for (let i = 0; i < stops.length; i++) {
            if (stops[i].selected)
                return stops[i];
        }
        return null;
    }
    // Where the lit disc's centre is, in the cluster's own pixels. It is a
    // binding, so it follows the disc while it widens to show its label.
    readonly property real litX: lit ? row.x + lit.x + lit.disc.width / 2 : -1

    // The marker stays where it last stood while it fades out. The very first
    // hover snaps it into place instead of sweeping in from the left edge.
    property real markX: 0
    property bool placed: false

    onLitXChanged: {
        if (litX < 0)
            return;
        markX = litX;
        placed = true;
    }

    // The cluster ends at the bar's right edge
    Binding {
        target: SurfaceState
        property: "bellInset"
        value: root.width - row.x - bellItem.x - bellItem.width / 2
    }

    // Each panel's own disc, so it hangs there however it was opened. Night light has no
    // disc of its own and hangs with Bluetooth.
    function insetOf(item: Item): real {
        return root.width - row.x - item.x - item.width / 2;
    }
    Binding {
        target: SurfaceState
        property: "insets"
        value: ({
                "volume": root.insetOf(volumeItem),
                "bluetooth": root.insetOf(btItem),
                "nightlight": root.insetOf(btItem),
                "network": root.insetOf(netItem),
                "quick": root.insetOf(batteryItem)
            })
    }

    BarRuler {
        anchors.left: parent.left
        anchors.right: parent.right
        y: 2
        inset: root.padding
        flat: true
        markX: root.markX
        markOpacity: root.lit ? 1 : 0
        glide: root.placed
    }

    Row {
        id: row

        x: root.padding
        spacing: Tokens.spaceMd

        UpdateItem {
            id: updateItem
        }
        CpuItem {
            id: cpuItem
        }
        BellItem {
            id: bellItem
        }
        VolumeItem {
            id: volumeItem
        }
        BluetoothItem {
            id: btItem
        }
        NetworkItem {
            id: netItem
        }
        BatteryItem {
            id: batteryItem
        }
    }
}
