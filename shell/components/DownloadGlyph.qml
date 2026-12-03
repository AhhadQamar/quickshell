// An arrow into a tray, drawn: a download.

import QtQuick
import qs.core
import QtQuick.Shapes

Glyph {
    id: root

    Shape {
        anchors.fill: parent
        layer.enabled: true
        layer.samples: 4

        // The arrow: shaft, then head
        Stroke {
            strokeColor: root.color

            PathPolyline {
                path: [Qt.point(8 * root.u, 2.2 * root.u), Qt.point(8 * root.u, 9.8 * root.u)]
            }
        }
        Stroke {
            strokeColor: root.color

            PathPolyline {
                path: [Qt.point(4.8 * root.u, 6.8 * root.u), Qt.point(8 * root.u, 10 * root.u), Qt.point(11.2 * root.u, 6.8 * root.u)]
            }
        }
        // The tray it lands in
        Stroke {
            strokeColor: root.color

            PathPolyline {
                path: [Qt.point(3 * root.u, 10.8 * root.u), Qt.point(3 * root.u, 13.4 * root.u), Qt.point(13 * root.u, 13.4 * root.u), Qt.point(13 * root.u, 10.8 * root.u)]
            }
        }
    }
}
