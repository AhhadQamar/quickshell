// A door with an arrow leaving through it, drawn: log out.

import QtQuick
import qs.core
import QtQuick.Shapes

Glyph {
    id: root

    Shape {
        anchors.fill: parent
        layer.enabled: true
        layer.samples: 4

        // The door frame, open on the right
        Stroke {
            strokeColor: root.color

            PathPolyline {
                path: [Qt.point(7 * root.u, 3 * root.u), Qt.point(3.5 * root.u, 3 * root.u), Qt.point(3.5 * root.u, 13 * root.u), Qt.point(7 * root.u, 13 * root.u)]
            }
        }
        // The arrow: shaft, then head
        Stroke {
            strokeColor: root.color

            PathPolyline {
                path: [Qt.point(6.5 * root.u, 8 * root.u), Qt.point(13 * root.u, 8 * root.u)]
            }
        }
        Stroke {
            strokeColor: root.color

            PathPolyline {
                path: [Qt.point(10.5 * root.u, 5.5 * root.u), Qt.point(13 * root.u, 8 * root.u), Qt.point(10.5 * root.u, 10.5 * root.u)]
            }
        }
    }
}
