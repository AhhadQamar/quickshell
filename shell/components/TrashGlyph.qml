// A bin, drawn: lid with its handle, a tapering body, two ribs. Clear everything.

import QtQuick
import qs.core
import QtQuick.Shapes

Glyph {
    id: root

    Shape {
        anchors.fill: parent
        layer.enabled: true
        layer.samples: 4

        // Lid and handle
        Stroke {
            strokeColor: root.color

            PathPolyline {
                path: [Qt.point(2.5 * root.u, 4.5 * root.u), Qt.point(13.5 * root.u, 4.5 * root.u)]
            }
        }
        Stroke {
            strokeColor: root.color

            PathPolyline {
                path: [Qt.point(6 * root.u, 4.5 * root.u), Qt.point(6 * root.u, 3 * root.u), Qt.point(10 * root.u, 3 * root.u), Qt.point(10 * root.u, 4.5 * root.u)]
            }
        }
        // Body
        Stroke {
            strokeColor: root.color

            PathPolyline {
                path: [Qt.point(4 * root.u, 4.5 * root.u), Qt.point(4.7 * root.u, 13.5 * root.u), Qt.point(11.3 * root.u, 13.5 * root.u), Qt.point(12 * root.u, 4.5 * root.u)]
            }
        }
        // Ribs
        Stroke {
            strokeColor: root.color

            PathPolyline {
                path: [Qt.point(6.8 * root.u, 7 * root.u), Qt.point(6.8 * root.u, 11.5 * root.u)]
            }
        }
        Stroke {
            strokeColor: root.color

            PathPolyline {
                path: [Qt.point(9.2 * root.u, 7 * root.u), Qt.point(9.2 * root.u, 11.5 * root.u)]
            }
        }
    }
}
