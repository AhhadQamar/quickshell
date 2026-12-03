// A page with a folded corner, drawn: a file.

import QtQuick
import qs.core
import QtQuick.Shapes

Glyph {
    id: root

    Shape {
        anchors.fill: parent
        layer.enabled: true
        layer.samples: 4

        // The page, then the fold, then two lines of text
        Stroke {
            strokeColor: root.color

            PathPolyline {
                path: [Qt.point(4 * root.u, 2 * root.u), Qt.point(9.5 * root.u, 2 * root.u), Qt.point(12.5 * root.u, 5 * root.u), Qt.point(12.5 * root.u, 14 * root.u), Qt.point(4 * root.u, 14 * root.u), Qt.point(4 * root.u, 2 * root.u)]
            }
        }
        Stroke {
            strokeColor: root.color

            PathPolyline {
                path: [Qt.point(9.5 * root.u, 2 * root.u), Qt.point(9.5 * root.u, 5 * root.u), Qt.point(12.5 * root.u, 5 * root.u)]
            }
        }
        Stroke {
            strokeColor: root.color

            PathPolyline {
                path: [Qt.point(6.7 * root.u, 8.6 * root.u), Qt.point(10 * root.u, 8.6 * root.u)]
            }
        }
        Stroke {
            strokeColor: root.color

            PathPolyline {
                path: [Qt.point(6.7 * root.u, 11.2 * root.u), Qt.point(10 * root.u, 11.2 * root.u)]
            }
        }
    }
}
