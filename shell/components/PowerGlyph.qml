// The power symbol, drawn: a circle open at the top with a bar standing in the gap.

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
                centerY: 8.6 * root.u
                radiusX: 5 * root.u
                radiusY: 5 * root.u
                startAngle: -55
                sweepAngle: 290
            }
        }
        Stroke {
            strokeColor: root.color

            PathPolyline {
                path: [Qt.point(8 * root.u, 2.2 * root.u), Qt.point(8 * root.u, 8 * root.u)]
            }
        }
    }
}
