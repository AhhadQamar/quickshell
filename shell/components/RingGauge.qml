// A ring that fills clockwise from the top: a faint track and a lit arc over it.
// Whatever is put inside it sits in the middle (a time and a few words).
import QtQuick
import QtQuick.Shapes
import qs.core

Item {
    id: root

    // How much of the ring is lit, 0..1
    property real value: 0
    property color tint: Tokens.accent
    property real lineWidth: 6
    default property alias content: inner.data
    readonly property real radius: Math.min(width, height) / 2 - lineWidth

    implicitWidth: 150
    implicitHeight: 150

    Shape {
        anchors.fill: parent
        layer.enabled: true
        layer.samples: 4

        ShapePath {
            strokeColor: Tokens.trackThin
            strokeWidth: root.lineWidth
            fillColor: "transparent"
            capStyle: ShapePath.RoundCap

            PathAngleArc {
                centerX: root.width / 2
                centerY: root.height / 2
                radiusX: root.radius
                radiusY: root.radius
                startAngle: -90
                sweepAngle: 360
            }
        }
        ShapePath {
            strokeColor: root.value < 0.004 ? "transparent" : root.tint
            strokeWidth: root.lineWidth
            fillColor: "transparent"
            capStyle: ShapePath.RoundCap

            PathAngleArc {
                centerX: root.width / 2
                centerY: root.height / 2
                radiusX: root.radius
                radiusY: root.radius
                startAngle: -90
                sweepAngle: 360 * Math.max(0, Math.min(1, root.value))
            }
        }
    }

    Item {
        id: inner

        anchors.centerIn: parent
    }
}
