// A screen with a play triangle, drawn: a video.

import QtQuick
import qs.core
import QtQuick.Shapes

Glyph {
    id: root

    Rectangle {
        x: 1.8 * root.u
        y: 3.2 * root.u
        width: 12.4 * root.u
        height: 9.6 * root.u
        radius: 2 * root.u
        antialiasing: true
        color: "transparent"
        border.color: root.color
        border.width: root.sw
    }

    Shape {
        anchors.fill: parent
        layer.enabled: true
        layer.samples: 4

        Stroke {
            strokeColor: root.color

            PathPolyline {
                path: [Qt.point(6.6 * root.u, 5.8 * root.u), Qt.point(10.6 * root.u, 8 * root.u), Qt.point(6.6 * root.u, 10.2 * root.u), Qt.point(6.6 * root.u, 5.8 * root.u)]
            }
        }
    }
}
