// The status cluster. Placeholders in phase 1: each chip opens its surface once
// that surface exists, and gets its live state from services/ in phase 2.
import QtQuick
import qs.core
import qs.components
import qs.services

Row {
    spacing: 6

    Repeater {
        model: [
            {icon: Icons.arrowDown, surface: "updater"},
            {icon: String.fromCodePoint(0xF061A), surface: "system"},
            {icon: Icons.bell, surface: "notifications"},
            {icon: Icons.speaker, surface: "volume"},
            {icon: Icons.bluetooth, surface: "bluetooth"},
            {icon: String.fromCodePoint(0xF05A9), surface: "network"},
            {icon: String.fromCodePoint(0xF0079), surface: "battery"}
        ]

        Chip {
            required property var modelData

            icon: modelData.icon
            active: SurfaceState.current === modelData.surface
            onClicked: SurfaceState.toggle(modelData.surface)
        }
    }
}
