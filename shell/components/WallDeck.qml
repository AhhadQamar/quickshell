// The wallpaper deck: cards laid in a row that overlap like a hand of cards, the chosen one large and
// in front and its neighbours smaller and dimmer behind it. The deck slides when the cursor moves, and
// the cards that show load the real image (the small thumbnail is there first, and the cards out of
// sight have none). The cards enter from the front outwards, and the edges of the deck dissolve
// into the panel. The front card carries a miniature of the shell in the wallpaper's colours. A click on a neighbour brings it forward; a click on the front card, or Enter, chooses it. The wheel moves one
// card at a time. The owner keeps `cursor`.
import QtQuick
import Quickshell.Widgets
import qs.core

Item {
    id: root

    property var model: []
    property int cursor: 0
    property string currentPath: ""
    // Paths marked with the heart
    property var favourites: []
    // The surface's reveal, 0..1
    property real reveal: 1
    // The front card's width, set by the owner; the height follows from the proportions of a screen
    property int cardW: 420
    readonly property int cardH: Math.round(cardW * 0.625)

    // How long a step takes: short while you are holding a key or spinning the wheel, so the deck keeps up
    property int stepMs: Tokens.moveMs
    property double lastStep: 0
    property real wheelAcc: 0

    signal picked(int index)
    signal applied(int index)

    implicitHeight: cardH + 16

    onCursorChanged: {
        const now = Date.now();
        stepMs = now - lastStep < 220 ? 120 : Tokens.moveMs;
        lastStep = now;
    }

    function recenter(): void {
        list.positionViewAtIndex(root.cursor, ListView.Center);
    }

    ListView {
        id: list

        anchors.fill: parent
        orientation: ListView.Horizontal
        // Negative: the cards overlap, each partly behind the one in front of it
        spacing: -Math.round(root.cardW * 0.3)
        clip: true
        interactive: false
        boundsBehavior: Flickable.StopAtBounds
        model: root.model
        currentIndex: root.cursor
        highlightRangeMode: ListView.StrictlyEnforceRange
        preferredHighlightBegin: (width - root.cardW) / 2
        preferredHighlightEnd: (width + root.cardW) / 2
        highlightMoveDuration: root.stepMs
        onCountChanged: root.recenter()
        Component.onCompleted: root.recenter()

        delegate: Item {
            id: card

            required property int index
            required property var modelData
            readonly property int dist: index - root.cursor
            readonly property bool current: dist === 0
            readonly property bool inUse: modelData.path === root.currentPath
            // 0..1: this card's own entrance while the panel opens, the front card first
            readonly property real appear: Math.max(0, Math.min(1, (root.reveal - 0.12 * Math.abs(dist)) / 0.5))

            width: root.cardW
            height: root.cardH
            // (a transform, because the list sets a delegate's y itself)
            transform: Translate {
                y: (list.height - card.height) / 2 + (1 - card.appear) * 14
            }
            // The one in front is on top, and each step away sits one lower
            z: 100 - Math.abs(dist)
            // A small pop when this one is chosen as the wallpaper
            property real pulse: 1
            scale: (current ? 1 : Math.max(0.55, 0.84 - (Math.abs(dist) - 1) * 0.1)) * pulse
            onInUseChanged: if (inUse && current)
                pop.restart()
            opacity: appear * (current ? 1 : (hover.hovered ? 0.85 : 0.6))

            SequentialAnimation {
                id: pop

                NumberAnimation {
                    target: card
                    property: "pulse"
                    to: 1.035
                    duration: Tokens.ms(90)
                    easing.type: Easing.OutQuad
                }
                NumberAnimation {
                    target: card
                    property: "pulse"
                    to: 1
                    duration: Tokens.ms(260)
                    easing.type: Easing.OutBack
                }
            }

            Behavior on scale {
                NumberAnimation {
                    duration: root.stepMs
                    easing.type: Tokens.easeMove
                }
            }
            Behavior on opacity {
                NumberAnimation {
                    duration: Tokens.fadeMs
                }
            }

            ClippingRectangle {
                anchors.fill: parent
                radius: Tokens.rowR + 4
                color: Tokens.fill
                border.width: card.current ? 2 : 1
                border.color: card.current ? Tokens.accent : Tokens.outline

                Image {
                    anchors.fill: parent
                    source: "file://" + card.modelData.thumb
                    asynchronous: true
                    fillMode: Image.PreserveAspectCrop
                    sourceSize.width: 320
                    sourceSize.height: 200
                }

                // The real image, for the cards you can see, at a size that fits the card: the
                // front one larger and uncached, the others smaller and kept
                Image {
                    id: sharp

                    anchors.fill: parent
                    source: Math.abs(card.dist) <= 2 ? "file://" + card.modelData.path : ""
                    asynchronous: true
                    cache: !card.current
                    fillMode: Image.PreserveAspectCrop
                    sourceSize.width: card.current ? root.cardW * 2 : Math.round(root.cardW * 0.9)
                    opacity: status === Image.Ready ? 1 : 0

                    Behavior on opacity {
                        NumberAnimation {
                            duration: sharp.status === Image.Ready ? Tokens.baseMs : 0
                        }
                    }
                }

                // The shell as it would look on this wallpaper, on the front card
                WallShellMock {
                    anchors.fill: parent
                    palette: card.modelData.palette
                    shown: card.current ? 1 : 0

                    Behavior on shown {
                        NumberAnimation {
                            duration: Tokens.moveMs
                            easing.type: Tokens.easeMove
                        }
                    }
                }

                // The cards behind sit under a veil
                Rectangle {
                    anchors.fill: parent
                    color: Matugen.background
                    opacity: card.current ? 0 : 0.3

                    Behavior on opacity {
                        NumberAnimation {
                            duration: Tokens.moveMs
                        }
                    }
                }

                WallHeart {
                    visible: root.favourites.indexOf(card.modelData.path) >= 0
                    anchors.left: parent.left
                    anchors.top: parent.top
                    anchors.margins: Tokens.spaceLg
                }

                // The one in use: the mark pops in when a wallpaper is chosen
                Rectangle {
                    opacity: card.inUse ? 1 : 0
                    scale: card.inUse ? 1 : 0.5
                    anchors.right: parent.right
                    anchors.top: parent.top
                    anchors.margins: Tokens.spaceLg
                    width: 22
                    height: 22
                    radius: 11
                    color: Qt.alpha(Matugen.background, 0.85)
                    border.width: 1
                    border.color: Tokens.ok

                    Behavior on opacity {
                        NumberAnimation {
                            duration: Tokens.fadeMs
                        }
                    }
                    Behavior on scale {
                        NumberAnimation {
                            duration: Tokens.moveMs
                            easing.type: Easing.OutBack
                        }
                    }

                    CheckGlyph {
                        anchors.centerIn: parent
                        width: 12
                        height: 12
                        color: Tokens.ok
                    }
                }
            }

            HoverHandler {
                id: hover

                cursorShape: Qt.PointingHandCursor
            }
            TapHandler {
                onTapped: card.current ? root.applied(card.index) : root.picked(card.index)
            }
        }

        WheelHandler {
            acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
            onWheel: event => {
                // One step for each notch of a wheel; a touchpad adds up until it has gone far enough
                root.wheelAcc += event.angleDelta.y !== 0 ? event.angleDelta.y : event.angleDelta.x;
                while (Math.abs(root.wheelAcc) >= 120) {
                    const dir = root.wheelAcc < 0 ? 1 : -1;
                    root.wheelAcc += dir * 120;
                    root.picked(Math.max(0, Math.min(root.model.length - 1, root.cursor + dir)));
                }
            }
        }
    }

    // The ends of the deck dissolve into the panel instead of being cut off
    Repeater {
        model: 2

        Rectangle {
            required property int index

            x: index === 0 ? 0 : root.width - width
            width: Math.round(root.width * 0.1)
            height: root.height
            z: 500

            gradient: Gradient {
                orientation: Gradient.Horizontal

                GradientStop {
                    position: 0
                    color: Qt.alpha(Matugen.background, index === 0 ? 0.9 : 0)
                }
                GradientStop {
                    position: 1
                    color: Qt.alpha(Matugen.background, index === 0 ? 0 : 0.9)
                }
            }
        }
    }
}
