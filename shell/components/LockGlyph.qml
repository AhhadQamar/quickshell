// A padlock, drawn: the body and a shackle (the top half of a circle) over it.

import QtQuick
import qs.core
import QtQuick.Shapes

Glyph {
    id: root

    Shape {
        anchors.fill: parent
        layer.enabled: true
        layer.samples: 4

        // The shackle: angle 0 points right and positive sweeps clockwise, so 180 plus
        // a sweep of 180 runs from the left foot over the top to the right foot.
        Stroke {
            strokeColor: root.color

            PathAngleArc {
                centerX: 8 * root.u
                centerY: 7.2 * root.u
                radiusX: 2.8 * root.u
                radiusY: 2.8 * root.u
                startAngle: 180
                sweepAngle: 180
            }
        }
    }

    Rectangle {
        x: 3 * root.u
        y: 7.2 * root.u
        width: 10 * root.u
        height: 6.8 * root.u
        radius: 1.5 * root.u
        antialiasing: true
        color: "transparent"
        border.color: root.color
        border.width: root.sw
    }
}
