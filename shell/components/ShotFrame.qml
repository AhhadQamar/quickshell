// The selection: a viewfinder drawn like the dial's ruler. The frame with its halo and the spark that circles it,
// the width and height on rulers outside, and the spectrum that runs round it while you work it.
// The pieces to pull (corners, edges), the thirds and the pills are ShotGrips, laid over it.
import QtQuick
import qs.core
import qs.components

// ---- The selection: a viewfinder drawn like the dial's ruler --------
// Corner brackets with a few ticks on each arm, a pill on each edge
// to pull, the width and height on rulers outside the frame, and
// thirds while you drag. Window mode names the window; screen mode
// sits the frame a little inside the screen so its corners show.
Item {
    required property var shot

    id: sel

    property real ins: shot.mode === 2 ? 14 : 0
    // The thirds show while you drag
    property real guides: shot.dragging ? 1 : 0
    readonly property real arm: Math.max(0, Math.min(28, width / 3, height / 3))
    // The rulers go on the side that has room
    readonly property bool roomAbove: y >= 34
    readonly property bool roomLeft: x >= 34
    readonly property real perimeter: 2 * (width + height)

    // The point d pixels round the frame, clockwise from the top left
    function around(d) {
        const P = perimeter;
        let t = ((d % P) + P) % P;
        if (t < width)
            return Qt.point(t, 0);
        t -= width;
        if (t < height)
            return Qt.point(width, t);
        t -= height;
        if (t < width)
            return Qt.point(width - t, height);
        t -= width;
        return Qt.point(0, height - t);
    }
    // A window keeps its own rounded corners (Hyprland's rounding), a
    // window that fills the screen has none. The brackets are for squares.
    readonly property real corner: shot.mode === 1 && !(shot.hw >= shot.viewW - 1 && shot.hh >= shot.viewH - 1) ? 14 : 0

    x: shot.hx + ins
    y: shot.hy + ins
    width: Math.max(0, shot.hw - 2 * ins)
    height: Math.max(0, shot.hh - 2 * ins)
    opacity: shot.hasTarget ? shot.clamp(shot.reveal * 2, 0, 1) : 0
    visible: opacity > 0.01

    Behavior on ins {
        NumberAnimation {
            duration: Tokens.moveMs
            easing.type: Tokens.easeMove
        }
    }
    Behavior on guides {
        NumberAnimation {
            duration: Tokens.baseMs
        }
    }
    Behavior on opacity {
        NumberAnimation {
            duration: Tokens.fadeMs
        }
    }

    // A faint halo just outside the frame
    Rectangle {
        anchors.fill: parent
        anchors.margins: -3
        radius: sel.corner > 0 ? sel.corner + 3 : 0
        color: "transparent"
        border.width: 3
        border.color: Qt.alpha(Matugen.accent, 0.12)
    }

    // The flash: a ring that leaves the frame when it locks on or a
    // ratio clicks in
    Rectangle {
        anchors.fill: parent
        anchors.margins: -(4 + 16 * (1 - shot.flash))
        radius: sel.corner > 0 ? sel.corner + 8 : 0
        color: "transparent"
        antialiasing: true
        border.width: 1.5
        // Washed with the palette by where the frame is across the screen, as the launcher does
        border.color: Qt.alpha(Qt.tint(Matugen.accent, Qt.alpha(shot.ringColor((sel.x + sel.width / 2) / shot.viewW * 0.83), 0.7)), 0.8 * shot.flash)
        visible: shot.flash > 0.01
    }

    // The frame: a hairline in the accent. In window mode the window
    // is washed with a little accent too.
    Rectangle {
        anchors.fill: parent
        anchors.margins: -shot.lock * 8
        radius: sel.corner
        color: Qt.alpha(Matugen.accent, shot.mode === 1 ? 0.1 : 0)
        border.width: 1
        border.color: Qt.alpha(Matugen.accent, 0.85)

        Behavior on color {
            ColorAnimation {
                duration: Tokens.baseMs
            }
        }

        EdgeLight {
            corner: Math.max(8, sel.corner)
        }
    }

    // The spark: a bead of accent that circles the frame while you
    // leave it alone, with a trail, and a dimmer one opposite
    Repeater {
        model: 2

        delegate: Item {
            id: comet

            required property int index

            Repeater {
                model: 9

                delegate: Rectangle {
                    id: bead

                    required property int index

                    readonly property point p: sel.around(shot.orbit + comet.index * sel.perimeter / 2 - index * 9)

                    width: 6 - index * 0.5
                    height: width
                    radius: width / 2
                    x: p.x - width / 2
                    y: p.y - height / 2
                    color: Matugen.accent
                    opacity: shot.dragging ? 0 : (1 - index / 9) * (comet.index === 0 ? 0.9 : 0.4)
                    visible: sel.width > 40 && sel.height > 40 && opacity > 0.02
                }
            }
        }
    }

    // Thirds
    Repeater {
        model: [1, 2]

        delegate: Item {
            required property int modelData

            Rectangle {
                x: sel.width * parent.modelData / 3
                width: 1
                height: sel.height
                color: Qt.alpha(Matugen.foreground, 0.2 * sel.guides)
                visible: sel.guides > 0.01
            }
            Rectangle {
                y: sel.height * parent.modelData / 3
                width: sel.width
                height: 1
                color: Qt.alpha(Matugen.foreground, 0.2 * sel.guides)
                visible: sel.guides > 0.01
            }
        }
    }

    // Pointing inside a region: a small dial of ticks at its middle,
    // which turns as you move the region, like the dial turning under
    // the ruler
    Item {
        x: sel.width / 2
        y: sel.height / 2
        opacity: shot.activeGrab === "move" && sel.width > 90 && sel.height > 90 ? 1 : 0
        visible: opacity > 0.01
        rotation: (sel.x + sel.y) * 1.2 + shot.orbit * 0.12
        scale: opacity > 0.5 ? 1 : 0.7

        Behavior on opacity {
            NumberAnimation {
                duration: Tokens.fadeMs
            }
        }
        Behavior on scale {
            NumberAnimation {
                duration: Tokens.moveMs
                easing.type: Tokens.easePop
            }
        }

        Repeater {
            model: 36

            delegate: Item {
                required property int index

                rotation: index * 10

                Rectangle {
                    x: -0.75
                    y: -26
                    width: 1.5
                    height: index % 9 === 0 ? 9 : 4
                    radius: 0.75
                    color: index % 9 === 0 ? Matugen.accent : Qt.alpha(Matugen.foreground, 0.55)
                }
            }
        }
    }

    // The middle, marked
    Rectangle {
        x: sel.width / 2 - 5
        y: sel.height / 2
        width: 10
        height: 1
        color: Qt.alpha(Matugen.accent, 0.7)
        visible: sel.width > 80 && sel.height > 80
    }
    Rectangle {
        x: sel.width / 2
        y: sel.height / 2 - 5
        width: 1
        height: 10
        color: Qt.alpha(Matugen.accent, 0.7)
        visible: sel.width > 80 && sel.height > 80
    }

    // The ratio badge: clicks in when the frame is a ratio you know
    ShotPill {
        x: sel.width / 2 - width / 2
        y: sel.height - height - 14
        text: shot.snapRatio !== "" ? shot.snapRatio : shot.lastRatio
        textColor: Matugen.accent
        opacity: shot.snapRatio !== "" && sel.width > 110 && sel.height > 70 ? 1 : 0
        visible: opacity > 0.01
        scale: opacity > 0.5 ? 1 : 0.8

        Behavior on opacity {
            NumberAnimation {
                duration: Tokens.fadeMs
            }
        }
        Behavior on scale {
            NumberAnimation {
                duration: Tokens.moveMs
                easing.type: Tokens.easePop
            }
        }
    }

    // ---- The four edges, as rulers ---------------------------------
    ShotRuler {
        horizontal: true
        length: sel.width
        along: shot.px - sel.x
        away: Math.abs(shot.py - sel.y)
        lit: shot.litEdges.indexOf("t") >= 0
    }
    ShotRuler {
        y: sel.height
        horizontal: true
        flip: true
        length: sel.width
        along: shot.px - sel.x
        away: Math.abs(shot.py - (sel.y + sel.height))
        lit: shot.litEdges.indexOf("b") >= 0
    }
    ShotRuler {
        horizontal: false
        length: sel.height
        along: shot.py - sel.y
        away: Math.abs(shot.px - sel.x)
        lit: shot.litEdges.indexOf("l") >= 0
    }
    ShotRuler {
        x: sel.width
        horizontal: false
        flip: true
        length: sel.height
        along: shot.py - sel.y
        away: Math.abs(shot.px - (sel.x + sel.width))
        lit: shot.litEdges.indexOf("r") >= 0
    }

    // An edge that is being pulled glows in the accent
    Rectangle {
        x: 0
        y: -1
        width: sel.width
        height: 2
        color: Matugen.accent
        opacity: shot.litEdges.indexOf("t") >= 0 ? 1 : 0

        Behavior on opacity {
            NumberAnimation {
                duration: Tokens.fadeMs
            }
        }
    }
    Rectangle {
        x: 0
        y: sel.height - 1
        width: sel.width
        height: 2
        color: Matugen.accent
        opacity: shot.litEdges.indexOf("b") >= 0 ? 1 : 0

        Behavior on opacity {
            NumberAnimation {
                duration: Tokens.fadeMs
            }
        }
    }
    Rectangle {
        x: -1
        y: 0
        width: 2
        height: sel.height
        color: Matugen.accent
        opacity: shot.litEdges.indexOf("l") >= 0 ? 1 : 0

        Behavior on opacity {
            NumberAnimation {
                duration: Tokens.fadeMs
            }
        }
    }
    Rectangle {
        x: sel.width - 1
        y: 0
        width: 2
        height: sel.height
        color: Matugen.accent
        opacity: shot.litEdges.indexOf("r") >= 0 ? 1 : 0

        Behavior on opacity {
            NumberAnimation {
                duration: Tokens.fadeMs
            }
        }
    }

    // The spectrum: while you work the frame the palette's colours run
    // round its edges (a ring that turns), and drain to the accent when
    // you let go. Each edge takes its own share of the ring.
    Rectangle {
        y: -1
        width: sel.width
        height: 2
        opacity: shot.heat
        visible: opacity > 0.01

        gradient: Gradient {
            orientation: Gradient.Horizontal

            GradientStop {
                position: 0
                color: shot.ringColor(shot.chase)
            }
            GradientStop {
                position: 0.5
                color: shot.ringColor(shot.chase + 0.5 * sel.width / sel.perimeter)
            }
            GradientStop {
                position: 1
                color: shot.ringColor(shot.chase + sel.width / sel.perimeter)
            }
        }
    }
    Rectangle {
        x: sel.width - 1
        width: 2
        height: sel.height
        opacity: shot.heat
        visible: opacity > 0.01

        gradient: Gradient {
            GradientStop {
                position: 0
                color: shot.ringColor(shot.chase + sel.width / sel.perimeter)
            }
            GradientStop {
                position: 0.5
                color: shot.ringColor(shot.chase + (sel.width + 0.5 * sel.height) / sel.perimeter)
            }
            GradientStop {
                position: 1
                color: shot.ringColor(shot.chase + (sel.width + sel.height) / sel.perimeter)
            }
        }
    }
    Rectangle {
        y: sel.height - 1
        width: sel.width
        height: 2
        opacity: shot.heat
        visible: opacity > 0.01

        gradient: Gradient {
            orientation: Gradient.Horizontal

            GradientStop {
                position: 0
                color: shot.ringColor(shot.chase + (2 * sel.width + sel.height) / sel.perimeter)
            }
            GradientStop {
                position: 0.5
                color: shot.ringColor(shot.chase + (1.5 * sel.width + sel.height) / sel.perimeter)
            }
            GradientStop {
                position: 1
                color: shot.ringColor(shot.chase + (sel.width + sel.height) / sel.perimeter)
            }
        }
    }
    Rectangle {
        x: -1
        width: 2
        height: sel.height
        opacity: shot.heat
        visible: opacity > 0.01

        gradient: Gradient {
            GradientStop {
                position: 0
                color: shot.ringColor(shot.chase + 1)
            }
            GradientStop {
                position: 0.5
                color: shot.ringColor(shot.chase + (2 * sel.width + 1.5 * sel.height) / sel.perimeter)
            }
            GradientStop {
                position: 1
                color: shot.ringColor(shot.chase + (2 * sel.width + sel.height) / sel.perimeter)
            }
        }
    }

    // The corners and edges to pull, the thirds and the readouts
    ShotGrips {
        shot: sel.shot
        sel: sel
        anchors.fill: parent
    }
}
