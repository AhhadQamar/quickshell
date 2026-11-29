// Workspaces 1 to 5. Phase 1 reads the focused workspace only; the slot logic
// from the old Spaces singleton moves into services/ in phase 2.
import QtQuick
import Quickshell.Hyprland
import qs.core
import qs.components

Row {
    spacing: 6

    Repeater {
        model: [1, 2, 3, 4, 5]

        Chip {
            required property int modelData

            text: String(modelData)
            active: !!Hyprland.focusedWorkspace && Hyprland.focusedWorkspace.id === modelData
            onClicked: Hyprland.dispatch("workspace " + modelData)
        }
    }
}
