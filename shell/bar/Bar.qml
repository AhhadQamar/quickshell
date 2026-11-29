// The bar content: three groups, each with a ruler strip above it.
import QtQuick
import qs.core
import qs.components

Item {
    id: root

    property string monitorName: ""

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

    Item {
        x: 12
        width: clock.width
        height: parent.height

        Ruler { y: 3; width: parent.width; from: 0.1; to: 0.9; marker: 0.6 }
        ClockPill { id: clock; y: 15 }
    }

    Workspaces {
        anchors.horizontalCenter: parent.horizontalCenter
        height: parent.height
        targetMonitor: root.monitorName
        maxWidth: root.width - 2 * Math.max(clock.width, status.width) - 64
    }

    Item {
        anchors.right: parent.right
        anchors.rightMargin: 12
        width: status.width
        height: parent.height

        Ruler { y: 3; width: parent.width; from: 0.05; to: 0.6; marker: 0.5 }
        StatusChips { id: status; y: 15 }
    }
}
