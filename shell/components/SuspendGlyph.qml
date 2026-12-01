// A crescent moon, drawn: suspend. Two arcs: the long way round the body (centre
// (8, 8), radius 5.6) and back along the bite taken out of it (centre (10.8, 5.4),
// radius 4.6). The angles are where the two circles cross.

import QtQuick
import qs.core
import QtQuick.Shapes

Glyph {
    id: root

    Shape {
        anchors.fill: parent
        layer.enabled: true
        layer.samples: 4

        Stroke {
            strokeColor: root.color

            PathAngleArc {
                centerX: 8 * root.u
                centerY: 8 * root.u
                radiusX: 5.6 * root.u
                radiusY: 5.6 * root.u
                startAngle: -97.5
                sweepAngle: -250.8
            }
            PathAngleArc {
                centerX: 10.8 * root.u
                centerY: 5.4 * root.u
                radiusX: 4.6 * root.u
                radiusY: 4.6 * root.u
                startAngle: 54.3
                sweepAngle: 165.6
            }
        }
    }
}
