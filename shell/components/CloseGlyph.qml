// A cross, drawn: dismiss or close.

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

            PathPolyline {
                path: [Qt.point(4.2 * root.u, 4.2 * root.u), Qt.point(11.8 * root.u, 11.8 * root.u)]
            }
        }
        Stroke {
            strokeColor: root.color

            PathPolyline {
                path: [Qt.point(11.8 * root.u, 4.2 * root.u), Qt.point(4.2 * root.u, 11.8 * root.u)]
            }
        }
    }
}
