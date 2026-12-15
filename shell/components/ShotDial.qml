// The stage that rises from the bottom edge: the feathered backing, the dial's ruler, the discs for the three
// modes and the accent underline. The mode's name, what it will capture and the buttons are ShotReadout.
import QtQuick
import QtQuick.Shapes
import qs.core
import qs.components

Item {
    required property var shot

    id: stage

    readonly property real cx: width / 2
    // Steps back while you drag, so it is not in the way of the picture
    property real fade: shot.dragging ? 0 : 1

    anchors.bottom: parent.bottom
    anchors.horizontalCenter: parent.horizontalCenter
    width: shot.stageW
    height: shot.bodyH
    clip: true
    opacity: Math.min(1, shot.reveal * 3) * fade
    visible: opacity > 0.01
    transform: Translate {
        y: (1 - shot.reveal) * (stage.height + 40)
    }

    Behavior on fade {
        NumberAnimation {
            duration: Tokens.fadeMs
        }
    }

    // Feathered backing: a soft dark ellipse keeps the words and the
    // scale readable over any picture without a visible panel edge.
    Shape {
        id: scrimShape

        readonly property real r: stage.width * 0.5

        x: stage.cx - r
        y: stage.height - r
        width: r * 2
        height: r * 2
        layer.enabled: true
        layer.samples: 4
        transform: Scale {
            origin.x: scrimShape.r
            origin.y: scrimShape.r
            yScale: stage.height * 0.96 / scrimShape.r
        }

        ShapePath {
            strokeColor: "transparent"
            startX: 0
            startY: scrimShape.r

            fillGradient: RadialGradient {
                centerX: scrimShape.r
                centerY: scrimShape.r
                centerRadius: scrimShape.r
                focalX: scrimShape.r
                focalY: scrimShape.r

                GradientStop {
                    position: 0
                    color: Qt.alpha(Matugen.background, 0.88)
                }
                GradientStop {
                    position: 0.55
                    color: Qt.alpha(Matugen.background, 0.6)
                }
                GradientStop {
                    position: 1
                    color: Qt.alpha(Matugen.background, 0)
                }
            }

            PathArc {
                x: scrimShape.r * 2
                y: scrimShape.r
                radiusX: scrimShape.r
                radiusY: scrimShape.r
            }
            PathArc {
                x: 0
                y: scrimShape.r
                radiusX: scrimShape.r
                radiusY: scrimShape.r
            }
        }
    }

    // Low accent light on the horizon
    Shape {
        id: horizon

        readonly property real r: stage.width * 0.46

        x: stage.cx - r
        y: stage.height - r
        width: r * 2
        height: r * 2
        layer.enabled: true
        layer.samples: 4
        transform: Scale {
            origin.x: horizon.r
            origin.y: horizon.r
            yScale: 0.42
        }

        ShapePath {
            strokeColor: "transparent"
            startX: 0
            startY: horizon.r

            fillGradient: RadialGradient {
                centerX: horizon.r
                centerY: horizon.r
                centerRadius: horizon.r
                focalX: horizon.r
                focalY: horizon.r

                GradientStop {
                    position: 0
                    color: Qt.alpha(Matugen.accent, 0.14)
                }
                GradientStop {
                    position: 0.5
                    color: Qt.alpha(Matugen.accent, 0.05)
                }
                GradientStop {
                    position: 1
                    color: Qt.alpha(Matugen.accent, 0)
                }
            }

            PathArc {
                x: horizon.r * 2
                y: horizon.r
                radiusX: horizon.r
                radiusY: horizon.r
            }
            PathArc {
                x: 0
                y: horizon.r
                radiusX: horizon.r
                radiusY: horizon.r
            }
        }
    }

    // ---- The ruler: it turns with the dial, and the ticks by the
    // middle rise a little, like a magnifier ----------------------
    Repeater {
        // Not kept around while the panel is hidden
        model: shot.shown ? shot.tickN : 0

        delegate: Rectangle {
            id: tick

            required property int index

            readonly property real s: (index - shot.tickN / 2) * shot.tickGap - (((shot.viewPos * shot.stepPx - shot.spinIn * shot.stepPx * 0.5) % (shot.tickGap * 10)) + shot.tickGap * 10) % (shot.tickGap * 10)
            readonly property real a: s / shot.dialNow
            readonly property real rr: shot.dialNow - shot.ruleDrop
            readonly property bool major: index % 10 === 0
            readonly property real near: Math.max(0, 1 - Math.abs(s) / 90)

            x: stage.cx + rr * Math.sin(a) - 0.75
            y: shot.topY + shot.dialNow - rr * Math.cos(a)
            width: 1.5
            height: (major ? 9 : 5) + 6 * near
            radius: 0.75
            antialiasing: true
            visible: Math.abs(a) < 1.2
            transformOrigin: Item.Top
            rotation: a * 180 / Math.PI
            color: Qt.tint(Qt.alpha(Matugen.foreground, major ? 0.46 : 0.28), Qt.alpha(Matugen.accent, 0.7 * near))
            opacity: shot.clamp((stage.cx - Math.abs(x - stage.cx)) / 90, 0, 1) * shot.clamp(shot.reveal * 2 - Math.abs(x - stage.cx) / stage.cx * 0.9, 0, 1)
        }
    }

    // The middle of the ruler: the accent's 2px, standing where the
    // selected mode is.
    Rectangle {
        x: stage.cx - 1
        y: shot.ruleY - 3
        width: 2
        height: 16
        radius: 1
        color: Matugen.accent
        opacity: shot.clamp(shot.reveal * 2 - 0.5, 0, 1)
    }

    // ---- The discs: Region, Window, Screen -------------------------
    Repeater {
        model: shot.modes

        delegate: Item {
            id: slot

            required property int index
            required property var modelData

            readonly property bool current: shot.mode === index
            readonly property real rel: index - shot.viewPos
            // Swung left while arriving, right while leaving
            readonly property real s: (rel - shot.spinIn) * shot.stepPx
            readonly property real a: s / shot.dialNow
            // 0 at rest, 1 when selected. Animated, so the disc swells.
            property real grow: current ? 1 : 0
            // 0..1 while the ring around a newly selected disc expands
            property real ping: 0
            // 0 at rest, 1 under the pointer: a gentle lift
            property real hover: area.containsMouse && !current ? 1 : 0
            readonly property real sz: shot.discSize + (shot.selectedSize - shot.discSize) * grow
            readonly property real dx: stage.cx + shot.dialNow * Math.sin(a)
            // The selected one also lifts a little off the dial
            readonly property real dy: shot.topY + shot.dialNow * (1 - Math.cos(a)) - 5 * grow
            // Arrive in a left-to-right wave, each with a small overshoot
            readonly property real appear: shot.clamp(shot.reveal * 2.2 - index * 0.12, 0, 1)
            readonly property real edge: shot.clamp((stage.cx - Math.abs(dx - stage.cx)) / 90, 0, 1)

            visible: opacity > 0.01
            width: sz
            height: sz
            x: dx - sz / 2
            y: dy - sz / 2
            z: current ? 20 : 10
            opacity: appear * edge
            scale: 0.55 + 0.45 * shot.backOut(appear)
            // Tilts along the dial, and rises from below as it arrives
            rotation: a * 180 / Math.PI * 0.6
            transform: Translate {
                y: (1 - slot.appear) * 30 - 3 * slot.hover
            }

            Behavior on hover {
                NumberAnimation {
                    duration: Tokens.baseMs
                    easing.type: Tokens.easeMove
                }
            }

            // Swells with a little overshoot, settles back without one
            Behavior on grow {
                NumberAnimation {
                    duration: Tokens.moveMs
                    easing.type: slot.current ? Tokens.easePop : Tokens.easeMove
                    easing.overshoot: 1.2
                }
            }

            // The selection moved to this one: a ring leaves it.
            onCurrentChanged: if (current && shot.isOpen && shot.reveal > 0.8)
                pingAnim.restart()

            NumberAnimation {
                id: pingAnim

                target: slot
                property: "ping"
                from: 0
                to: 1
                duration: Tokens.sweepMs
                easing.type: Tokens.easeMove
            }

            // Ring that leaves a newly selected disc.
            Rectangle {
                anchors.centerIn: parent
                width: parent.width + 14 + 34 * slot.ping
                height: width
                radius: width / 2
                color: "transparent"
                antialiasing: true
                visible: slot.ping > 0.001 && slot.ping < 0.999
                border.width: 1.5
                border.color: Qt.alpha(Matugen.accent, 0.5 * (1 - slot.ping))
            }

            // Breathing ring around the selected disc.
            Rectangle {
                anchors.centerIn: parent
                width: parent.width + 12
                height: width
                radius: width / 2
                color: "transparent"
                antialiasing: true
                visible: slot.grow > 0.05
                border.width: 1
                border.color: Qt.alpha(Matugen.accent, slot.grow * (0.25 + 0.25 * shot.breath))
            }

            // Glass, like the bar: one flat surface with a hairline
            // outline, lit in the accent once selected.
            Rectangle {
                anchors.fill: parent
                radius: width / 2
                antialiasing: true
                color: Tokens.card
                border.width: 1
                border.color: slot.current ? Qt.alpha(Matugen.accent, 0.9) : Qt.alpha(Matugen.foreground, slot.hover > 0.5 ? 0.5 : 0.32)

                Behavior on border.color {
                    ColorAnimation {
                        duration: Tokens.baseMs
                    }
                }
            }

            // The soft tint inside the glass
            Rectangle {
                anchors.fill: parent
                anchors.margins: 1
                radius: width / 2
                antialiasing: true
                color: Qt.alpha(Matugen.accent, slot.current ? Tokens.tintAlpha : 0)

                Behavior on color {
                    ColorAnimation {
                        duration: Tokens.baseMs
                    }
                }
            }

            // Light catching the top edge, as on the bar
            EdgeLight {
                corner: slot.width / 2
            }

            ShotGlyph {
                anchors.centerIn: parent
                width: slot.sz * 0.42
                height: width
                kind: slot.modelData.id
                color: slot.current ? Matugen.accent : Matugen.foreground
                opacity: slot.current ? 1 : 0.8
                // Stays upright while the disc tilts with the dial
                rotation: -slot.rotation
            }

            MouseArea {
                id: area

                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: shot.mode = slot.index
            }
        }
    }

    // Accent underline under the selected disc; it breathes with the ring.
    Rectangle {
        readonly property real rel: shot.mode - shot.viewPos
        readonly property real a: (rel - shot.spinIn) * shot.stepPx / shot.dialNow

        width: 20 + 10 * shot.breath
        height: 2
        radius: 1
        color: Matugen.accent
        x: stage.cx + shot.dialNow * Math.sin(a) - width / 2
        y: shot.topY + shot.dialNow * (1 - Math.cos(a)) - 5 + shot.selectedSize / 2 + 6
        rotation: a * 180 / Math.PI
        opacity: shot.clamp(shot.reveal * 2 - 0.6, 0, 1)
    }

    // The mode and what it will capture, and where it goes
    ShotReadout {
        shot: stage.shot
        stage: stage
        anchors.fill: parent
    }
}
