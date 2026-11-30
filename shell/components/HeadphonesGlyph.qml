// Headphones, drawn: a band over the head and a cup on each side. The picture
// for an audio output that is headphones or a headset.
//
// On the 16-unit grid the band is the top half of a circle centred at (8, 8)
// with radius 5, and the two cups hang from its ends at x = 3 and x = 13.

import QtQuick
import qs.core
import QtQuick.Shapes

Glyph {
    id: root

    Shape {
        anchors.fill: parent
        layer.enabled: true
        layer.samples: 4

        // The band. Angle 0 points right and positive sweeps clockwise, so 180
        // plus a sweep of 180 goes from the left end over the top to the right.
        Stroke {
            strokeColor: root.color

            PathAngleArc {
                centerX: 8 * root.u
                centerY: 8 * root.u
                radiusX: 5 * root.u
                radiusY: 5 * root.u
                startAngle: 180
                sweepAngle: 180
            }
        }
    }

    // The cups: two small rounded outlines
    Repeater {
        model: [1.75, 11.75]

        Rectangle {
            required property real modelData

            x: modelData * root.u
            y: 8 * root.u
            width: 2.5 * root.u
            height: 5 * root.u
            radius: 1.1 * root.u
            antialiasing: true
            color: "transparent"
            border.color: root.color
            border.width: root.sw
        }
    }
}
