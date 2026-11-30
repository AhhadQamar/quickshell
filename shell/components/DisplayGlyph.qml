// A display, drawn: the screen and its stand. The picture for an audio output
// that is a monitor or a TV (HDMI or DisplayPort).
//
// On the 16-unit grid the screen is the rounded box from (1.5, 2.5) to
// (14.5, 11), and the stand is a stem at x = 8 with a foot along y = 13.5.

import QtQuick
import qs.core
import QtQuick.Shapes

Glyph {
    id: root

    Rectangle {
        x: 1.5 * root.u
        y: 2.5 * root.u
        width: 13 * root.u
        height: 8.5 * root.u
        radius: 1.5 * root.u
        antialiasing: true
        color: "transparent"
        border.color: root.color
        border.width: root.sw
    }

    Shape {
        anchors.fill: parent
        layer.enabled: true
        layer.samples: 4

        // Stem, then the foot: one unbroken line (it walks back over itself)
        Stroke {
            strokeColor: root.color

            PathPolyline {
                path: [Qt.point(8 * root.u, 11 * root.u), Qt.point(8 * root.u, 13.5 * root.u), Qt.point(5.5 * root.u, 13.5 * root.u), Qt.point(10.5 * root.u, 13.5 * root.u)]
            }
        }
    }
}
