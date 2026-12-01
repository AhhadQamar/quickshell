// Now-playing chip for the bar. Shows only while a track is loaded.
//   A small record spins while it plays; click it to play / pause.
//   hover: previous / play-pause / next unfold beside it      scroll: volume
//   click the title (or right-click anywhere on the chip): open the music surface
// On a narrow bar the bar tells it how much room there is (maxWidth): the title
// goes first (the record stays), and below that the chip hides, so it never runs
// into the workspaces.
//
// The dial in miniature: a glass capsule with the record in it and a short
// hairline ruler over it that IS the progress (lit ticks behind the marker, the
// marker where the track has got to). Under the pointer the capsule takes the
// accent, as every status disc does. Lyrics on the chip come with the music surface.
import QtQuick
import qs.core
import qs.components
import qs.services

Item {
    id: root

    // Room the bar can give this chip
    property real maxWidth: 100000
    // Room between the chip's ends and its glass
    readonly property int padding: Tokens.spaceMd
    // A bare record: its glass plus the padding (Bar.qml reserves the same)
    readonly property real fixedWidth: Tokens.chip + padding * 2
    // Transport button width, and what hover adds (three buttons and gaps)
    readonly property int buttonW: 20
    // What is left for the title
    readonly property real labelRoom: Math.max(0, maxWidth - fixedWidth - Tokens.spaceMd - (hover.hovered ? 3 * buttonW + 3 * Tokens.spaceSm : 0))
    readonly property string caption: Music.artist !== "" ? Music.title + "  ·  " + Music.artist : Music.title
    // 0..1..0 while hovered: the ring breathes with it
    property real breath: 0

    implicitHeight: Tokens.barH
    implicitWidth: glass.implicitWidth + padding * 2
    visible: Music.hasTrack && maxWidth >= fixedWidth

    // One transport button. `shown` grows it from nothing and fades it in; at
    // width 0 it is hidden, so Row leaves no gap for it.
    component Transport: Item {
        id: btn

        property string symbol: ""
        property bool strong: false
        property bool shown: false

        signal clicked

        width: shown ? root.buttonW : 0
        height: root.buttonW
        visible: width > 0.5
        opacity: shown ? 1 : 0
        scale: btnTap.pressed ? 0.88 : 1

        Behavior on width {
            NumberAnimation {
                duration: Tokens.baseMs
                easing.type: Tokens.easeMove
            }
        }
        Behavior on opacity {
            NumberAnimation {
                duration: Tokens.fadeMs
            }
        }
        Behavior on scale {
            NumberAnimation {
                duration: Tokens.pressMs
                easing.type: Tokens.easePress
            }
        }

        Icon {
            anchors.centerIn: parent
            text: btn.symbol
            tint: btn.strong || btnHover.hovered ? Tokens.accent : Tokens.text
        }

        TapHandler {
            id: btnTap

            onTapped: btn.clicked()
        }
        HoverHandler {
            id: btnHover

            cursorShape: Qt.PointingHandCursor
        }
    }

    // A new track: the title slides in
    Connections {
        target: Music

        function onTitleChanged(): void {
            swap.restart();
        }
    }

    ParallelAnimation {
        id: swap

        NumberAnimation {
            target: labelShift
            property: "x"
            from: 12
            to: 0
            duration: Tokens.moveMs
            easing.type: Tokens.easeMove
        }
        NumberAnimation {
            target: labelText
            property: "opacity"
            from: 0
            to: 1
            duration: Tokens.moveMs
            easing.type: Tokens.easeMove
        }
    }

    // Breath, only while the pointer is on the chip
    SequentialAnimation {
        running: hover.hovered
        loops: Animation.Infinite

        NumberAnimation {
            target: root
            property: "breath"
            from: 0
            to: 1
            duration: Tokens.ambientMs * 2
            easing.type: Tokens.easeAmbient
        }
        NumberAnimation {
            target: root
            property: "breath"
            from: 1
            to: 0
            duration: Tokens.ambientMs * 2
            easing.type: Tokens.easeAmbient
        }
    }

    // The progress, as a ruler over the glass
    BarRuler {
        anchors.left: glass.left
        anchors.right: glass.right
        y: 2
        markX: inset + Music.progress * (width - inset * 2)
        fillX: markX
    }

    // Ring round the capsule under the pointer; it breathes
    Rectangle {
        anchors.centerIn: glass
        width: glass.width + 4
        height: glass.height + 4
        radius: height / 2
        color: "transparent"
        antialiasing: true
        visible: hover.hovered
        border.width: 1
        border.color: Qt.alpha(Tokens.accent, 0.2 + 0.2 * root.breath)
    }

    Rectangle {
        id: glass

        x: root.padding
        anchors.verticalCenter: parent.verticalCenter
        implicitHeight: Tokens.chip
        // The record has 3px round it; the end gets more when a title follows
        implicitWidth: row.implicitWidth + 3 + (label.visible ? Tokens.spaceLg : 3)
        radius: height / 2
        antialiasing: true
        clip: true
        color: hover.hovered ? Qt.alpha(Tokens.accent, Tokens.tintAlpha) : Tokens.well
        border.width: 1
        border.color: hover.hovered ? Qt.alpha(Tokens.accent, 0.6) : Tokens.outline

        Behavior on color {
            ColorAnimation {
                duration: Tokens.baseMs
            }
        }
        Behavior on border.color {
            ColorAnimation {
                duration: Tokens.baseMs
            }
        }
        Behavior on implicitWidth {
            NumberAnimation {
                duration: Tokens.fadeMs
                easing.type: Tokens.easeMove
            }
        }

        EdgeLight {
            corner: glass.height
        }

        Row {
            id: row

            x: 3
            anchors.verticalCenter: parent.verticalCenter
            spacing: Tokens.spaceSm

            // The record
            Item {
                id: disc

                anchors.verticalCenter: parent.verticalCenter
                width: 18
                height: 18

                // `paused` may only be set on a running animation
                RotationAnimator {
                    target: disc
                    from: 0
                    to: 360
                    duration: 5000
                    loops: Animation.Infinite
                    running: root.visible
                    paused: running && !Music.playing
                }

                Rectangle {
                    anchors.fill: parent
                    radius: width / 2
                    antialiasing: true
                    color: Tokens.vinyl
                    border.width: 1
                    border.color: Qt.alpha(Tokens.vinylLight, 0.12)
                }
                // One groove, and a bright edge so the spin is visible
                Rectangle {
                    anchors.centerIn: parent
                    width: 13
                    height: 13
                    radius: 6.5
                    color: "transparent"
                    border.width: 1
                    border.color: Qt.alpha(Tokens.vinylLight, 0.08)
                }
                Rectangle {
                    x: parent.width - 5
                    y: parent.height / 2 - 1
                    width: 3
                    height: 2
                    radius: 1
                    color: Qt.alpha(Tokens.vinylLight, 0.35)
                }
                Rectangle {
                    anchors.centerIn: parent
                    width: 8
                    height: 8
                    radius: 4
                    antialiasing: true

                    gradient: Gradient {
                        GradientStop {
                            position: 0
                            color: Qt.lighter(Tokens.accent, 1.25)
                        }
                        GradientStop {
                            position: 1
                            color: Qt.darker(Tokens.accent, 1.6)
                        }
                    }
                }

                TapHandler {
                    onTapped: Music.playPause()
                }
                HoverHandler {
                    cursorShape: Qt.PointingHandCursor
                }
            }

            Transport {
                shown: hover.hovered
                anchors.verticalCenter: parent.verticalCenter
                symbol: Icons.prev
                onClicked: Music.prev()
            }
            Transport {
                shown: hover.hovered
                anchors.verticalCenter: parent.verticalCenter
                strong: true
                symbol: Music.playing ? Icons.pause : Icons.play
                onClicked: Music.playPause()
            }
            Transport {
                shown: hover.hovered
                anchors.verticalCenter: parent.verticalCenter
                symbol: Icons.next
                onClicked: Music.next()
            }

            Item {
                id: label

                anchors.verticalCenter: parent.verticalCenter
                visible: root.labelRoom >= 44
                width: Math.min(labelText.implicitWidth, root.labelRoom)
                height: glass.height
                clip: true

                Behavior on width {
                    NumberAnimation {
                        duration: Tokens.fadeMs
                        easing.type: Tokens.easeMove
                    }
                }

                Label {
                    id: labelText

                    anchors.verticalCenter: parent.verticalCenter
                    text: root.caption
                    elide: Text.ElideRight
                    width: Math.min(implicitWidth, label.width)
                    font.pixelSize: Tokens.fsPill
                    font.weight: Font.Medium

                    transform: Translate {
                        id: labelShift
                    }
                }

                TapHandler {
                    onTapped: SurfaceState.toggle("music")
                }
            }
        }
    }

    HoverHandler {
        id: hover

        cursorShape: Qt.PointingHandCursor
    }
    TapHandler {
        acceptedButtons: Qt.RightButton
        onTapped: SurfaceState.toggle("music")
    }
    WheelHandler {
        onWheel: event => Music.nudge(event.angleDelta.y)
    }
}
