// The last minute of traffic: download as a filled line in the accent, upload as a quiet one.
// `add` takes one reading in bytes a second; the scale follows the largest in view.
import QtQuick
import QtQuick.Shapes
import qs.core

Item {
    id: root

    readonly property int points: 60
    property var downs: []
    property var ups: []
    // Never scaled below 64 KB/s, so a quiet line stays flat instead of showing noise
    readonly property real peak: Math.max(65536, ...downs, ...ups)

    function add(down: real, up: real): void {
        downs = downs.concat(down).slice(-points);
        ups = ups.concat(up).slice(-points);
    }

    function clear(): void {
        downs = [];
        ups = [];
    }

    // Newest at the right edge
    function line(values, w: real, h: real): var {
        const step = w / (points - 1);
        return values.map((v, i) => Qt.point(w - (values.length - 1 - i) * step, h - 1 - (h - 2) * v / peak));
    }

    function area(values, w: real, h: real): var {
        const path = line(values, w, h);
        if (path.length < 2)
            return [];
        return [Qt.point(path[0].x, h)].concat(path, [Qt.point(w, h)]);
    }

    implicitHeight: 48
    clip: true

    Rectangle {
        anchors.bottom: parent.bottom
        width: parent.width
        height: 1
        color: Tokens.trackThin
    }

    Shape {
        anchors.fill: parent
        preferredRendererType: Shape.CurveRenderer

        ShapePath {
            strokeColor: "transparent"
            fillGradient: LinearGradient {
                x1: 0
                y1: 0
                x2: 0
                y2: root.height

                GradientStop {
                    position: 0
                    color: Qt.alpha(Tokens.accent, 0.14)
                }
                GradientStop {
                    position: 1
                    color: Qt.alpha(Tokens.accent, 0)
                }
            }

            PathPolyline {
                path: root.area(root.downs, root.width, root.height)
            }
        }
        ShapePath {
            strokeColor: Qt.alpha(Tokens.accent, 0.75)
            strokeWidth: 1.5
            fillColor: "transparent"

            PathPolyline {
                path: root.line(root.downs, root.width, root.height)
            }
        }
        ShapePath {
            strokeColor: Tokens.dim
            strokeWidth: 1
            fillColor: "transparent"

            PathPolyline {
                path: root.line(root.ups, root.width, root.height)
            }
        }
    }
}
