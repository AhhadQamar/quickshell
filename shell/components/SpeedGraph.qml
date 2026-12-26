// The last minute of traffic: download as a smooth filled curve in the accent, upload as a
// quiet one. `add` takes one reading in bytes a second, once a second; the curve glides left
// between them. The scale follows the largest in view, and hovering reads a moment back.
import QtQuick
import QtQuick.Shapes
import qs.core

Item {
    id: root

    readonly property int points: 60
    // One more than shows: the oldest slides out past the left edge
    property var downs: new Array(points + 1).fill(0)
    property var ups: new Array(points + 1).fill(0)
    // How many of them are real readings
    property int filled: 0
    // Writes a speed for the labels
    property var format: bytes => Math.round(bytes / 1024) + " KB/s"
    readonly property real peak: Math.max(0, ...downs, ...ups)
    // The top guide line: the next round figure above the peak
    readonly property real ceiling: roundUp(peak)
    property real scaleTop: ceiling
    readonly property real step: width / (points - 1)
    // How far right of its place the curve still is
    property real shift: 0

    // The reading under the pointer, or -1
    readonly property int hoveredIndex: {
        if (!hover.hovered || filled === 0)
            return -1;
        const i = points - Math.round((width - hover.point.position.x) / step);
        return i > points - filled && i <= points ? i : -1;
    }

    function add(down: real, up: real): void {
        downs = downs.concat(down).slice(-points - 1);
        ups = ups.concat(up).slice(-points - 1);
        filled = Math.min(points + 1, filled + 1);
        glide.restart();
    }

    function clear(): void {
        downs = new Array(points + 1).fill(0);
        ups = new Array(points + 1).fill(0);
        filled = 0;
    }

    // 1, 2 or 5 times a power of ten, in KB or MB, so half of it is round too. Never below
    // 100 KB/s, so a quiet line stays flat instead of showing noise.
    function roundUp(bytes: real): real {
        const unit = bytes > 1000 * 1024 ? 1024 * 1024 : 1024;
        const n = Math.max(bytes / unit, unit === 1024 ? 100 : 1);
        const ten = Math.pow(10, Math.floor(Math.log10(n)));
        return [1, 2, 5, 10].find(m => m * ten >= n) * ten * unit;
    }

    function xOf(index: int): real {
        return width - (points - index) * step;
    }

    function yOf(value: real): real {
        return height - 2 - (height - 30) * value / scaleTop;
    }

    // Level at each reading, so the curve never dips under the baseline or overshoots a peak
    function curve(values, w: real, h: real, top: real): string {
        let d = "M " + xOf(0) + " " + yOf(values[0]);
        for (let i = 1; i < values.length; i++) {
            const mid = xOf(i) - step / 2;
            d += " C " + mid + " " + yOf(values[i - 1]) + " " + mid + " " + yOf(values[i]) + " " + xOf(i) + " " + yOf(values[i]);
        }
        return d;
    }

    implicitHeight: 92

    Behavior on scaleTop {
        NumberAnimation {
            duration: Tokens.baseMs
            easing.type: Tokens.easeMove
        }
    }

    NumberAnimation {
        id: glide

        target: root
        property: "shift"
        from: Tokens.reduceMotion ? 0 : root.step
        to: 0
        duration: Tokens.ms(1000)
    }

    HoverHandler {
        id: hover
    }

    // Half and full scale, each with its figure
    Repeater {
        model: [0.5, 1]

        Rectangle {
            id: guide

            required property real modelData

            y: root.yOf(root.scaleTop * modelData)
            width: root.width
            height: 1
            color: Tokens.trackThin
            opacity: 0.8

            Caption {
                anchors.right: parent.right
                anchors.bottom: parent.top
                text: root.format(root.ceiling * guide.modelData)
            }
        }
    }

    Item {
        anchors.fill: parent
        clip: true

        Shape {
            x: root.shift
            width: root.width
            height: root.height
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
                        color: Qt.alpha(Tokens.accent, 0.16)
                    }
                    GradientStop {
                        position: 1
                        color: Qt.alpha(Tokens.accent, 0)
                    }
                }

                PathSvg {
                    path: root.curve(root.downs, root.width, root.height, root.scaleTop) + " L " + root.width + " " + root.height + " L " + root.xOf(0) + " " + root.height + " Z"
                }
            }
            ShapePath {
                strokeColor: Qt.alpha(Tokens.accent, 0.8)
                strokeWidth: 1.5
                fillColor: "transparent"

                PathSvg {
                    path: root.curve(root.downs, root.width, root.height, root.scaleTop)
                }
            }
            ShapePath {
                strokeColor: Qt.alpha(Tokens.dim, 0.6)
                strokeWidth: 1
                fillColor: "transparent"

                PathSvg {
                    path: root.curve(root.ups, root.width, root.height, root.scaleTop)
                }
            }
        }
    }

    // The moment under the pointer
    Rectangle {
        visible: root.hoveredIndex >= 0
        x: root.xOf(root.hoveredIndex)
        width: 1
        height: root.height
        color: Tokens.outline
    }
    Rectangle {
        visible: root.hoveredIndex >= 0
        x: root.xOf(root.hoveredIndex) - width / 2
        y: root.yOf(root.downs[root.hoveredIndex] ?? 0) - height / 2
        width: 6
        height: 6
        radius: 3
        color: Tokens.accent
    }

    // Above the top guide: the peak, or the moment under the pointer
    Caption {
        anchors.left: parent.left
        anchors.top: parent.top
        text: root.hoveredIndex < 0 ? "Peak " + root.format(root.peak) : (root.points - root.hoveredIndex) + " s ago  ·  ↓ " + root.format(root.downs[root.hoveredIndex] ?? 0) + "  ↑ " + root.format(root.ups[root.hoveredIndex] ?? 0)
    }
}
