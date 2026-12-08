// The clock's dial: the time in a glass disc, ringed by a track and a lit arc that drains
// with `frac` (0..1). While something runs a faint outer ring breathes with `breath`. The arc
// sweeps in with `intro` when the panel opens.
import QtQuick
import QtQuick.Shapes
import qs.core

Item {
    id: root

    property real frac: 0
    property color tint: Tokens.accent
    property bool running: false
    // An alarm that is off: the dial steps back
    property bool dimmed: false
    property real intro: 1
    property real breath: 0
    property string time: ""
    property string sub: ""

    implicitWidth: 124
    implicitHeight: 124

    // Faint ring round the dial, breathing while it runs
    Rectangle {
        anchors.centerIn: parent
        width: 124
        height: 124
        radius: 62
        color: "transparent"
        antialiasing: true
        visible: root.running
        border.width: 1
        border.color: Qt.alpha(root.tint, 0.12 + 0.18 * root.breath)
    }

    // The glass disc
    Rectangle {
        anchors.centerIn: parent
        width: 112
        height: 112
        radius: 56
        antialiasing: true
        color: Tokens.well
        border.width: 1
        border.color: Tokens.outline

        EdgeLight {
            corner: parent.height
        }
    }

    Shape {
        anchors.fill: parent
        layer.enabled: true
        layer.samples: 4
        opacity: root.dimmed ? 0.4 : 1

        // The track
        ShapePath {
            strokeColor: Tokens.trackThin
            strokeWidth: 2
            fillColor: "transparent"

            PathAngleArc {
                centerX: 62
                centerY: 62
                radiusX: 56
                radiusY: 56
                startAngle: -90
                sweepAngle: 359.9
            }
        }
        // What is left
        ShapePath {
            strokeColor: Qt.alpha(root.tint, 0.95)
            strokeWidth: 3
            fillColor: "transparent"
            capStyle: ShapePath.RoundCap

            PathAngleArc {
                centerX: 62
                centerY: 62
                radiusX: 56
                radiusY: 56
                startAngle: -90
                sweepAngle: Math.min(359.9, 360 * Math.max(0, Math.min(1, root.frac)) * root.intro)
            }
        }
    }

    Column {
        anchors.centerIn: parent
        spacing: 0

        Label {
            anchors.horizontalCenter: parent.horizontalCenter
            text: root.time
            color: root.dimmed ? Tokens.dim : Tokens.text
            font.pixelSize: root.time.length > 5 ? Tokens.fsReadoutSm : Tokens.fsReadout
            font.bold: true
        }
        Label {
            anchors.horizontalCenter: parent.horizontalCenter
            text: root.sub
            color: root.running ? root.tint : Tokens.dim
            font.pixelSize: Tokens.fsCaption
            font.letterSpacing: 1.4
            font.capitalization: Font.AllUppercase

            Behavior on color {
                ColorAnimation {
                    duration: Tokens.fadeMs
                }
            }
        }
    }
}
