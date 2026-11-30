// A check mark, drawn: two strokes meeting in a soft corner. It marks the
// chosen row in a list (ChoiceRow).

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
                path: [Qt.point(3 * root.u, 8.5 * root.u), Qt.point(6.5 * root.u, 12 * root.u), Qt.point(13 * root.u, 4.5 * root.u)]
            }
        }
    }
}
