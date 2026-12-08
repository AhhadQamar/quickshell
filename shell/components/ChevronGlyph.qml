// A chevron, drawn: previous or next. `dir` is -1 for pointing left, 1 for right.
import QtQuick
import qs.core
import QtQuick.Shapes

Glyph {
    id: root

    property int dir: 1
    // x on the 16-unit grid, mirrored for a chevron pointing left
    function gx(v: real): real {
        return (dir < 0 ? 16 - v : v) * root.u;
    }

    Shape {
        anchors.fill: parent
        layer.enabled: true
        layer.samples: 4

        Stroke {
            strokeColor: root.color

            PathPolyline {
                path: [Qt.point(root.gx(5.8), 3.6 * root.u), Qt.point(root.gx(10.2), 8 * root.u), Qt.point(root.gx(5.8), 12.4 * root.u)]
            }
        }
    }
}
