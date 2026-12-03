// A folder with its tab, drawn: a folder, or an archive.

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
                path: [Qt.point(2 * root.u, 4 * root.u), Qt.point(6.2 * root.u, 4 * root.u), Qt.point(7.6 * root.u, 5.8 * root.u), Qt.point(14 * root.u, 5.8 * root.u), Qt.point(14 * root.u, 13 * root.u), Qt.point(2 * root.u, 13 * root.u), Qt.point(2 * root.u, 4 * root.u)]
            }
        }
    }
}
