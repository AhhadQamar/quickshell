// The parts of the selection you pull: a bracket and a glass disc at each corner, a pill on each edge, the
// thirds while you drag, and the pills that name the size (or the window, or the screen).
// They are laid over the frame and share its size, so `sel` is the frame they belong to.
import QtQuick
import qs.core
import qs.components

Item {
    required property var shot
    required property Item sel

        // The corners: a bracket, and a glass disc that pops out of the
        // one you are pulling, like the discs on the dial.
        Repeater {
            // corner x, corner y, which way its arms point, and its name
            model: [[0, 0, 1, 1, "tl"], [1, 0, -1, 1, "tr"], [1, 1, -1, -1, "br"], [0, 1, 1, -1, "bl"]]

            delegate: Item {
                id: corner

                required property var modelData

                readonly property int dx: modelData[2]
                readonly property int dy: modelData[3]
                readonly property bool active: shot.activeCorner === modelData[4]
                // Where this corner is round the ring, and its colour: the accent at rest, its slice of the spectrum while you work
                readonly property real ringAt: modelData[4] === "tl" ? 0 : (modelData[4] === "tr" ? sel.width / sel.perimeter : (modelData[4] === "br" ? (sel.width + sel.height) / sel.perimeter : (2 * sel.width + sel.height) / sel.perimeter))
                readonly property color tone: Qt.tint(Matugen.accent, Qt.alpha(shot.ringColor(shot.chase + ringAt), 0.9 * shot.heat))

                visible: sel.corner === 0
                x: sel.width * modelData[0] - dx * shot.lock * 14
                y: sel.height * modelData[1] - dy * shot.lock * 14

                Rectangle {
                    x: corner.dx > 0 ? -1.5 : -sel.arm + 1.5
                    y: -1.5
                    width: sel.arm
                    height: 3
                    radius: 1.5
                    color: corner.tone
                }
                Rectangle {
                    x: -1.5
                    y: corner.dy > 0 ? -1.5 : -sel.arm + 1.5
                    width: 3
                    height: sel.arm
                    radius: 1.5
                    color: corner.tone
                }

                // Fine ticks along both arms, pointing in, like the ruler
                Repeater {
                    model: sel.arm > 24 ? 3 : 0

                    delegate: Item {
                        id: armTick

                        required property int index

                        readonly property real at: 8 + index * 6
                        readonly property real len: 6 - index * 1.5

                        Rectangle {
                            x: corner.dx > 0 ? armTick.at : -armTick.at - 1
                            y: corner.dy > 0 ? 3 : -3 - armTick.len
                            width: 1
                            height: armTick.len
                            color: Qt.alpha(Matugen.accent, 0.7)
                        }
                        Rectangle {
                            x: corner.dx > 0 ? 3 : -3 - armTick.len
                            y: corner.dy > 0 ? armTick.at : -armTick.at - 1
                            width: armTick.len
                            height: 1
                            color: Qt.alpha(Matugen.accent, 0.7)
                        }
                    }
                }

                Rectangle {
                    x: -7
                    y: -7
                    width: 14
                    height: 14
                    radius: 7
                    antialiasing: true
                    color: Tokens.card
                    border.width: 1.5
                    border.color: Matugen.accent
                    opacity: corner.active ? 1 : 0
                    scale: corner.active ? 1 : 0.4
                    visible: opacity > 0.01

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

                    Rectangle {
                        anchors.centerIn: parent
                        width: 4
                        height: 4
                        radius: 2
                        color: Matugen.accent
                    }
                }
            }
        }

        // The edges: a small glass pill on each, to pull. Quiet until the
        // pointer comes near; the one being pulled fills with the accent.
        Repeater {
            // which edge, where along the frame (as fractions), and whether it runs sideways
            model: [["t", 0.5, 0, true], ["b", 0.5, 1, true], ["l", 0, 0.5, false], ["r", 1, 0.5, false]]

            delegate: Item {
                id: edge

                required property var modelData

                readonly property bool sideways: modelData[3]
                readonly property bool lit: shot.activeGrab === modelData[0]
                // How close the pointer is to this pill: 0 far, 1 on it
                readonly property real near: {
                    const dx = shot.px - (sel.x + x);
                    const dy = shot.py - (sel.y + y);
                    return shot.clamp(1 - Math.sqrt(dx * dx + dy * dy) / 150, 0, 1);
                }
                readonly property bool roomy: (sideways ? sel.width : sel.height) > 90

                x: sel.width * modelData[1]
                y: sel.height * modelData[2]
                opacity: shot.mode === 0 && roomy ? (shot.dragging ? (lit ? 1 : 0) : 0.3 + 0.7 * Math.max(near, lit ? 1 : 0)) : 0
                visible: opacity > 0.01

                Behavior on opacity {
                    NumberAnimation {
                        duration: Tokens.fadeMs
                    }
                }

                Rectangle {
                    anchors.centerIn: parent
                    width: edge.sideways ? 26 : 7
                    height: edge.sideways ? 7 : 26
                    radius: 3.5
                    antialiasing: true
                    color: edge.lit ? Matugen.accent : Tokens.card
                    border.width: 1.5
                    border.color: Qt.alpha(Matugen.accent, 0.9)
                    scale: edge.lit ? 1.2 : 1

                    Behavior on color {
                        ColorAnimation {
                            duration: Tokens.baseMs
                        }
                    }
                    Behavior on scale {
                        NumberAnimation {
                            duration: Tokens.moveMs
                            easing.type: Tokens.easePop
                        }
                    }
                }
            }
        }

        // The width, on a ruler above the frame (below it with no room)
        Item {
            y: sel.roomAbove ? -18 : sel.height + 18
            width: sel.width
            visible: shot.mode !== 2 && sel.width > 60

            Rectangle {
                width: parent.width
                height: 1
                color: Qt.alpha(Matugen.accent, 0.5)
            }
            Rectangle {
                x: 0
                y: -4
                width: 1
                height: 9
                color: Qt.alpha(Matugen.accent, 0.8)
            }
            Rectangle {
                x: parent.width - 1
                y: -4
                width: 1
                height: 9
                color: Qt.alpha(Matugen.accent, 0.8)
            }
            ShotPill {
                x: parent.width / 2 - width / 2
                y: -height / 2
                text: String(Math.round(shot.tw * shot.dpr))
            }
        }

        // The height, on a ruler beside it
        Item {
            x: sel.roomLeft ? -18 : sel.width + 18
            height: sel.height
            visible: shot.mode !== 2 && sel.height > 60

            Rectangle {
                width: 1
                height: parent.height
                color: Qt.alpha(Matugen.accent, 0.5)
            }
            Rectangle {
                x: -4
                y: 0
                width: 9
                height: 1
                color: Qt.alpha(Matugen.accent, 0.8)
            }
            Rectangle {
                x: -4
                y: parent.height - 1
                width: 9
                height: 1
                color: Qt.alpha(Matugen.accent, 0.8)
            }
            Item {
                y: parent.height / 2

                ShotPill {
                    anchors.centerIn: parent
                    rotation: -90
                    text: String(Math.round(shot.th * shot.dpr))
                }
            }
        }

        // Window mode: whose window this is
        ShotPill {
            x: 10
            y: 10
            visible: shot.mode === 1 && shot.hoverWin !== null && sel.width > 90 && text !== ""
            text: shot.hoverWin ? shot.hoverWin.cls : ""
            textColor: Matugen.accent
        }

        // Screen mode: the monitor, in the middle
        ShotPill {
            x: sel.width / 2 - width / 2
            y: sel.height / 2 - height - 14
            visible: shot.mode === 2
            text: (shot.targetScreen ? shot.targetScreen.name + "   \u00b7   " : "") + shot.dimsText
        }
}
