// The bar content, left to right: the clock and the countdown chip; the workspaces, centred; and on
// the right the media chip, the tray and the status cluster. Each group has its
// own ruler strip above it.
import QtQuick
import qs.core
import qs.components
import qs.services

Item {
    id: root

    property string monitorName: ""

    // What the right side needs apart from the media chip. The workspaces
    // reserve room for a bare chip (the record); the chip then takes whatever
    // is left beside them.
    readonly property real rightFixed: tray.width + cluster.width
    readonly property real chipExtra: media.fixedWidth
    readonly property int centreGap: 64

    Rectangle {
        x: 18
        width: parent.width - 36
        height: 1
        gradient: Gradient {
            orientation: Gradient.Horizontal
            GradientStop { position: 0; color: "transparent" }
            GradientStop { position: 0.5; color: Tokens.highlight }
            GradientStop { position: 1; color: "transparent" }
        }
    }

    // The clock, and beside it the time left of a running countdown
    Row {
        id: leftGroup

        x: 12
        height: parent.height

        Item {
            width: clock.width
            height: parent.height

            Ruler { y: 3; width: parent.width; from: 0.1; to: 0.9; marker: 0.6 }
            ClockPill { id: clock; y: 15 }
        }

        ClockChip {
            id: countdown

            onClicked: SurfaceState.toggleAt("clock", clock.centerX())
        }
    }

    Workspaces {
        id: workspaces

        anchors.horizontalCenter: parent.horizontalCenter
        height: parent.height
        targetMonitor: root.monitorName
        // Keep clear of the clock and the right side, which may differ in width
        maxWidth: root.width - 2 * Math.max(leftGroup.width, root.rightFixed + (Music.hasTrack ? root.chipExtra : 0)) - root.centreGap
    }

    Row {
        anchors.right: parent.right
        height: parent.height

        MediaChip {
            id: media

            maxWidth: root.width / 2 - workspaces.width / 2 - 16 - root.rightFixed
        }

        TrayGroup {
            id: tray
        }

        StatusCluster {
            id: cluster
        }
    }
}
