// A circular arrow, drawn: reboot. Most of a circle (centre (8, 8), radius 4.9) with
// an arrowhead where it ends.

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
                radiusX: 4.9 * root.u
                radiusY: 4.9 * root.u
                startAngle: -50
                sweepAngle: 285
            }
        }
        Stroke {
            strokeColor: root.color

            PathPolyline {
                path: [Qt.point(2.5 * root.u, 3.8 * root.u), Qt.point(5.2 * root.u, 4 * root.u), Qt.point(4.4 * root.u, 6.6 * root.u)]
            }
        }
    }
}
