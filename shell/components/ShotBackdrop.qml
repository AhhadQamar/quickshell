// What lies under the tool: the frozen picture of the screen, the dim in four pieces around the hole,
// and the scan line that crosses the picture as it arrives.
import QtQuick
import Quickshell.Wayland
import qs.core

Item {
    required property var shot
    anchors.fill: parent

    // The still picture of the screen
    Loader {
        id: frozen

        anchors.fill: parent
        active: shot.shown
        onItemChanged: shot.frozenItem = item

        sourceComponent: ScreencopyView {
            captureSource: shot.targetScreen
            live: false
            onHasContentChanged: {
                if (hasContent)
                    shot.beginReveal();
            }
            Component.onCompleted: captureFrame()
        }
    }

    // The dim, in four pieces around the hole
    Rectangle {
        x: 0
        y: 0
        width: shot.viewW
        height: shot.hy
        color: shot.dimColor
    }
    Rectangle {
        x: 0
        y: shot.hy + shot.hh
        width: shot.viewW
        height: Math.max(0, shot.viewH - shot.hy - shot.hh)
        color: shot.dimColor
    }
    Rectangle {
        x: 0
        y: shot.hy
        width: shot.hx
        height: shot.hh
        color: shot.dimColor
    }
    Rectangle {
        x: shot.hx + shot.hw
        y: shot.hy
        width: Math.max(0, shot.viewW - shot.hx - shot.hw)
        height: shot.hh
        color: shot.dimColor
    }

    // The scan: a line crosses the frozen picture as it arrives, in the
    // palette's colours, with a soft trail above it
    Rectangle {
        readonly property real at: shot.scan * (shot.viewH + 90) - 90

        x: 0
        y: at
        width: shot.viewW
        height: 90
        visible: shot.scan > 0.001 && shot.scan < 0.999

        gradient: Gradient {
            GradientStop {
                position: 0
                color: Qt.alpha(Matugen.accent, 0)
            }
            GradientStop {
                position: 1
                color: Qt.alpha(Matugen.accent, 0.16)
            }
        }

        Rectangle {
            y: parent.height - 1
            width: parent.width
            height: 2

            gradient: Gradient {
                orientation: Gradient.Horizontal

                GradientStop {
                    position: 0
                    color: shot.ringColor(0)
                }
                GradientStop {
                    position: 0.2
                    color: shot.ringColor(0.17)
                }
                GradientStop {
                    position: 0.4
                    color: shot.ringColor(0.34)
                }
                GradientStop {
                    position: 0.6
                    color: shot.ringColor(0.5)
                }
                GradientStop {
                    position: 0.8
                    color: shot.ringColor(0.67)
                }
                GradientStop {
                    position: 1
                    color: shot.ringColor(0.83)
                }
            }
        }
    }

    // Crosshair while nothing is selected yet: two hairlines that are
    // strongest at the pointer and fade out along their length, like the
    // ruler ticks that wake beside it
    Rectangle {
        x: shot.px
        y: shot.py - 300
        width: 1
        height: 600
        opacity: shot.mode === 0 && !shot.hasSel && !shot.dragging && shot.px >= 0 ? 1 : 0

        gradient: Gradient {
            GradientStop {
                position: 0
                color: Qt.alpha(Matugen.foreground, 0)
            }
            GradientStop {
                position: 0.5
                color: Qt.alpha(Matugen.foreground, 0.55)
            }
            GradientStop {
                position: 1
                color: Qt.alpha(Matugen.foreground, 0)
            }
        }

        Behavior on opacity {
            NumberAnimation {
                duration: Tokens.fadeMs
            }
        }
    }
    Rectangle {
        x: shot.px - 300
        y: shot.py
        width: 600
        height: 1
        opacity: shot.mode === 0 && !shot.hasSel && !shot.dragging && shot.px >= 0 ? 1 : 0

        gradient: Gradient {
            orientation: Gradient.Horizontal

            GradientStop {
                position: 0
                color: Qt.alpha(Matugen.foreground, 0)
            }
            GradientStop {
                position: 0.5
                color: Qt.alpha(Matugen.foreground, 0.55)
            }
            GradientStop {
                position: 1
                color: Qt.alpha(Matugen.foreground, 0)
            }
        }

        Behavior on opacity {
            NumberAnimation {
                duration: Tokens.fadeMs
            }
        }
    }
}
