// The top of the downloads panel: a light behind the speed that grows with it, the speed as a
// big light number, the last minute drawn as a soft hill, what is left, and the limits.
import QtQuick
import QtQuick.Layouts
import QtQuick.Shapes
import qs.core

Item {
    id: root

    // The line above the number: "idle", "downloading", or a message
    property string label: ""
    property bool labelBad: false
    property string number: "0"
    property string unit: ""
    // Bytes per second now, and the last readings (oldest first)
    property real speed: 0
    property var history: []
    property int historyLength: 64
    property string leftText: ""
    property string statsText: ""
    property string downText: ""
    property string upText: ""
    property string parallelText: ""

    signal downLimit
    signal upLimit
    signal fewer
    signal more
    signal tipped(string text)

    // The light behind the speed (it spills a little past the edges of the panel's content)
    Item {
        id: glow

        x: -Tokens.panelPad
        y: -Tokens.panelPad
        width: root.width + Tokens.panelPad * 2
        height: 190
        clip: true

        property real level: Math.min(1, root.speed / (12 * 1048576))
        property real drift: 0

        Behavior on level {
            NumberAnimation {
                duration: Tokens.sweepMs * 2
                easing.type: Tokens.easeMove
            }
        }

        SequentialAnimation on drift {
            running: root.visible && root.speed > 0 && !Tokens.reduceMotion
            loops: Animation.Infinite

            NumberAnimation {
                from: -24
                to: 24
                duration: Tokens.ambientMs * 10
                easing.type: Tokens.easeAmbient
            }
            NumberAnimation {
                from: 24
                to: -24
                duration: Tokens.ambientMs * 10
                easing.type: Tokens.easeAmbient
            }
        }

        Shape {
            anchors.fill: parent

            ShapePath {
                strokeColor: "transparent"
                startX: 0
                startY: 0
                fillGradient: RadialGradient {
                    centerX: 190 + glow.drift
                    centerY: 50
                    centerRadius: 200
                    focalX: centerX
                    focalY: centerY

                    GradientStop {
                        position: 0
                        color: Qt.alpha(Tokens.accent, 0.05 + 0.2 * glow.level)
                    }
                    GradientStop {
                        position: 1
                        color: Qt.alpha(Tokens.accent, 0)
                    }
                }

                PathLine {
                    x: glow.width
                    y: 0
                }
                PathLine {
                    x: glow.width
                    y: glow.height
                }
                PathLine {
                    x: 0
                    y: glow.height
                }
                PathLine {
                    x: 0
                    y: 0
                }
            }
        }
    }

    // The last minute of speed as a soft hill; the dot is now
    Item {
        id: graph

        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        height: 48

        readonly property real peak: Math.max(1048576, Math.max.apply(null, root.history.concat([0])))
        readonly property real step: width / Math.max(1, root.historyLength - 1)
        readonly property var pts: {
            const n = root.historyLength;
            const out = [];
            for (let i = 0; i < n; i++) {
                const at = i - (n - root.history.length);
                const v = at >= 0 ? root.history[at] : 0;
                out.push(Qt.point(i * step, height - 4 - (height - 12) * Math.min(1, v / peak)));
            }
            return out;
        }
        readonly property var area: [Qt.point(0, height)].concat(pts).concat([Qt.point(width, height)])

        Shape {
            anchors.fill: parent
            layer.enabled: true
            layer.samples: 4

            ShapePath {
                strokeColor: "transparent"
                strokeWidth: 1
                fillGradient: LinearGradient {
                    x1: 0
                    y1: 0
                    x2: 0
                    y2: graph.height

                    GradientStop {
                        position: 0
                        color: Qt.alpha(Tokens.text, 0.1)
                    }
                    GradientStop {
                        position: 1
                        color: Qt.alpha(Tokens.text, 0)
                    }
                }

                PathPolyline {
                    path: graph.area
                }
            }
            ShapePath {
                strokeColor: root.speed > 0 ? Qt.alpha(Tokens.accent, 0.75) : Qt.alpha(Tokens.text, 0.3)
                strokeWidth: 1.25
                fillColor: "transparent"
                joinStyle: ShapePath.RoundJoin

                PathPolyline {
                    path: graph.pts
                }
            }
        }

        Rectangle {
            readonly property point last: graph.pts.length > 0 ? graph.pts[graph.pts.length - 1] : Qt.point(0, graph.height)

            x: last.x - width / 2 - 2
            y: last.y - height / 2
            width: 5
            height: 5
            radius: 2.5
            color: Tokens.accent
        }
    }

    ColumnLayout {
        x: 0
        y: 2
        spacing: 0

        Label {
            Layout.maximumWidth: root.width - 380
            text: root.label
            color: root.labelBad ? Tokens.critical : Tokens.dim
            font.pixelSize: Tokens.fsChip
            elide: Text.ElideRight
        }
        RowLayout {
            spacing: Tokens.spaceMd

            Label {
                Layout.alignment: Qt.AlignBaseline
                text: root.number
                color: root.speed > 0 ? Tokens.text : Tokens.dim
                font.pixelSize: Tokens.fsHuge
                font.weight: Font.Light
                font.letterSpacing: -1.5
            }
            Label {
                Layout.alignment: Qt.AlignBaseline
                text: root.unit
                color: Tokens.dim
                font.pixelSize: Tokens.fsBody
            }
        }
    }

    ColumnLayout {
        anchors.right: parent.right
        y: 4
        width: 340
        spacing: Tokens.spaceXs

        Label {
            Layout.alignment: Qt.AlignRight
            text: root.leftText
            font.pixelSize: Tokens.fsBody
        }
        Label {
            Layout.fillWidth: true
            horizontalAlignment: Text.AlignRight
            text: root.statsText
            color: Tokens.dim
            font.pixelSize: Tokens.fsChip
            elide: Text.ElideLeft
        }
        RowLayout {
            Layout.alignment: Qt.AlignRight
            Layout.topMargin: Tokens.spaceSm
            spacing: Tokens.spaceSm

            TextButton {
                compact: true
                text: root.downText
                onClicked: root.downLimit()
                onHoveredChanged: root.tipped(hovered ? "Speed limit for downloads" : "")
            }
            TextButton {
                compact: true
                text: root.upText
                onClicked: root.upLimit()
                onHoveredChanged: root.tipped(hovered ? "Speed limit for seeding" : "")
            }
            IconButton {
                size: 24
                glyph: Icons.minus
                tip: "Fewer at once"
                onClicked: root.fewer()
                onHoveredChanged: root.tipped(hovered ? tip : "")
            }
            Label {
                Layout.preferredWidth: 28
                horizontalAlignment: Text.AlignHCenter
                text: root.parallelText
                font.bold: true
                font.pixelSize: Tokens.fsMeta
            }
            IconButton {
                size: 24
                glyph: Icons.plus
                tip: "More at once"
                onClicked: root.more()
                onHoveredChanged: root.tipped(hovered ? tip : "")
            }
        }
    }
}
