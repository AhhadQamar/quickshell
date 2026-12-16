// A big app icon (or a drawn glyph, when `glyph` is set) on a small glass plate, with a soft glow of the accent behind it.
// The glow stays inside `glowReach` pixels of the plate, so nothing needs clipping.
import QtQuick
import QtQuick.Shapes
import qs.core

Item {
    id: root

    property string source: ""
    // A drawn picture (a Component, one of the *Glyph files), coloured with the accent
    property Component glyph: null
    // The glow's colour (a critical notification glows red)
    property color tint: Tokens.accent
    // Shown on the plate when there is no picture, or it will not load
    property string letter: ""
    property int plate: 64
    property int glowReach: 14
    property bool round: false
    readonly property int span: plate + glowReach * 2

    implicitWidth: plate
    implicitHeight: plate

    Shape {
        x: -root.glowReach
        y: -root.glowReach
        width: root.span
        height: root.span

        ShapePath {
            strokeColor: "transparent"
            fillGradient: RadialGradient {
                centerX: root.span / 2
                centerY: root.span / 2
                centerRadius: root.span / 2
                focalX: root.span / 2
                focalY: root.span / 2

                GradientStop {
                    position: 0.55
                    color: Qt.alpha(root.tint, 0.30)
                }
                GradientStop {
                    position: 1
                    color: Qt.alpha(root.tint, 0)
                }
            }
            startX: 0
            startY: 0

            PathLine {
                x: root.span
                y: 0
            }
            PathLine {
                x: root.span
                y: root.span
            }
            PathLine {
                x: 0
                y: root.span
            }
            PathLine {
                x: 0
                y: 0
            }
        }
    }

    Rectangle {
        anchors.fill: parent
        radius: root.round ? width / 2 : width * 0.28
        color: Tokens.fill
        border.width: 1
        border.color: Tokens.outlineHi
    }

    AppIcon {
        id: pic

        anchors.centerIn: parent
        visible: root.glyph === null
        size: root.plate - 16
        source: root.source
    }

    GlyphSlot {
        anchors.centerIn: parent
        visible: root.glyph !== null
        glyph: root.glyph
        size: Math.round(root.plate * 0.46)
        tone: Tokens.accent
    }

    Label {
        anchors.centerIn: parent
        visible: root.glyph === null && root.letter !== "" && !pic.ready
        text: root.letter
        color: root.tint
        font.pixelSize: Math.round(root.plate * 0.4)
        font.weight: Font.DemiBold
    }
}
