// A globe, drawn: the outline, one meridian and the equator. It stands for "the web".
// On a 16-unit grid the outline is a circle of radius 5.8 around (8, 8); the meridian is
// the same height but narrow.

import QtQuick
import qs.core
import QtQuick.Shapes

Glyph {
    id: root

    Shape {
        anchors.fill: parent
        layer.enabled: true
        layer.samples: 4

        // Each circle is two half arcs: angle 0 points right and positive sweeps clockwise
        Stroke {
            strokeColor: root.color

            PathAngleArc {
                centerX: 8 * root.u
                centerY: 8 * root.u
                radiusX: 5.8 * root.u
                radiusY: 5.8 * root.u
                startAngle: 0
                sweepAngle: 180
            }
            PathAngleArc {
                centerX: 8 * root.u
                centerY: 8 * root.u
                radiusX: 5.8 * root.u
                radiusY: 5.8 * root.u
                startAngle: 180
                sweepAngle: 180
            }
            PathAngleArc {
                centerX: 8 * root.u
                centerY: 8 * root.u
                radiusX: 2.6 * root.u
                radiusY: 5.8 * root.u
                startAngle: 0
                sweepAngle: 180
            }
            PathAngleArc {
                centerX: 8 * root.u
                centerY: 8 * root.u
                radiusX: 2.6 * root.u
                radiusY: 5.8 * root.u
                startAngle: 180
                sweepAngle: 180
            }
            PathPolyline {
                path: [Qt.point(2.2 * root.u, 8 * root.u), Qt.point(13.8 * root.u, 8 * root.u)]
            }
        }
    }
}
