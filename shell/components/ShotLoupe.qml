// The guide lines an edge has clicked onto, and the loupe: the pixels under the pointer, magnified,
// while you place a corner.
import QtQuick
import Quickshell.Widgets
import qs.core
import qs.components

Item {
    required property var shot
    anchors.fill: parent

    // The guides: the line an edge has clicked onto, across the whole
    // screen, with its pixel position at the end. It flashes as it catches.
    Rectangle {
        x: shot.guideX - 0.5
        y: 0
        width: 1 + shot.guideFlash
        height: shot.viewH
        color: Qt.alpha(Matugen.accent, 0.5 + 0.45 * shot.guideFlash)
        visible: shot.dragging && shot.guideX >= 0

        ShotPill {
            x: -width / 2
            y: 10
            text: Math.round(shot.guideX * shot.dpr)
            textColor: Matugen.accent
        }
    }
    Rectangle {
        x: 0
        y: shot.guideY - 0.5
        width: shot.viewW
        height: 1 + shot.guideFlash
        color: Qt.alpha(Matugen.accent, 0.5 + 0.45 * shot.guideFlash)
        visible: shot.dragging && shot.guideY >= 0

        ShotPill {
            x: 10
            y: -height / 2
            text: Math.round(shot.guideY * shot.dpr)
            textColor: Matugen.accent
        }
    }

    // The loupe: the pixels under the pointer, magnified, while you place
    // a corner. A glass disc with the accent's ring (it breathes with the
    // dial's) and a fine crosshair; where the pointer is reads out under
    // it. It sits to the lower right of the pointer and turns to the
    // other side near the edges of the screen.
    Item {
        id: loupe

        readonly property int size: 128
        readonly property int zoom: 8
        readonly property real span: size / zoom
        readonly property int gap: 26
        readonly property bool shown: shot.mode === 0 && shot.px >= 0 && (shot.dragging || !shot.hasSel)
        readonly property bool flipX: shot.px + gap + size > shot.viewW - 8
        readonly property bool flipY: shot.py + gap + height > shot.viewH - 8

        width: size
        height: size + 28
        x: flipX ? shot.px - gap - size : shot.px + gap
        y: flipY ? shot.py - gap - height : shot.py + gap
        opacity: shown ? shot.clamp(shot.reveal * 2, 0, 1) : 0
        scale: shown ? 1 : 0.85
        visible: opacity > 0.01

        Behavior on opacity {
            NumberAnimation {
                duration: Tokens.fadeMs
            }
        }
        Behavior on scale {
            NumberAnimation {
                duration: Tokens.baseMs
                easing.type: Tokens.easePop
            }
        }

        ClippingRectangle {
            width: loupe.size
            height: loupe.size
            radius: loupe.size / 2
            color: Tokens.card

            // The frozen picture, a few pixels of it, blown up
            ShaderEffectSource {
                anchors.fill: parent
                visible: shot.frozenItem !== null
                sourceItem: shot.frozenItem
                sourceRect: Qt.rect(shot.px - loupe.span / 2, shot.py - loupe.span / 2, loupe.span, loupe.span)
                live: true
                smooth: false
            }

            // A fine crosshair with a gap in the middle, so the pixel you
            // are placing stays in view. Each arm: x, y, width, height.
            Repeater {
                model: [[0, 63.5, 56, 1], [72, 63.5, 56, 1], [63.5, 0, 1, 56], [63.5, 72, 1, 56]]

                delegate: Rectangle {
                    required property var modelData

                    x: modelData[0]
                    y: modelData[1]
                    width: modelData[2]
                    height: modelData[3]
                    color: Qt.alpha(Matugen.accent, 0.6)
                }
            }
            Rectangle {
                anchors.centerIn: parent
                width: 3
                height: 3
                radius: 1.5
                color: Matugen.accent
            }
        }

        // The ring, a breathing halo outside it, and the light on its top edge
        Rectangle {
            width: loupe.size
            height: loupe.size
            radius: width / 2
            antialiasing: true
            color: "transparent"
            border.width: 1.5
            border.color: Qt.alpha(Qt.tint(Matugen.accent, Qt.alpha(shot.ringColor(shot.chase), 0.85 * shot.heat)), 0.9)

            EdgeLight {
                corner: loupe.size / 2
            }
        }
        Rectangle {
            x: -5
            y: -5
            width: loupe.size + 10
            height: width
            radius: width / 2
            antialiasing: true
            color: "transparent"
            border.width: 1
            border.color: Qt.alpha(Matugen.accent, 0.15 + 0.2 * shot.breath)
        }

        ShotPill {
            anchors.horizontalCenter: parent.horizontalCenter
            y: loupe.size + 8
            text: Math.round(shot.px * shot.dpr) + "  \u00b7  " + Math.round(shot.py * shot.dpr)
        }
    }
}
