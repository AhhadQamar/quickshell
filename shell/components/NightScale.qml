// The temperature scale of the night light: a ruler whose every tick is the colour the screen
// will take at that temperature, warm on the left and cool on the right, and a bead that rides
// it where you are. Drag it, or use the wheel, to change the temperature. Emits moved(temp)
// while it is dragged or scrolled, and released() when the pointer lets go.
import QtQuick
import qs.core

Item {
    id: root

    property int from: 2000
    property int to: 6500
    property int value: 3500
    property int stepSize: 100
    // False while the filter is off: the ticks fade to a hint of what it would do
    property bool on: true
    // Temperatures to mark under the scale (the presets)
    property var marks: []
    readonly property int hoverTemp: area.containsMouse && !area.pressed ? tempAt(area.mouseX) : -1
    // Where the ticks stand: a strip for the bubble above, a row for the marks below
    readonly property real mid: 24
    readonly property int count: Math.max(2, Math.floor(width / 6))
    readonly property real frac: (value - from) / Math.max(1, to - from)
    property real shown: area.pressed ? held : frac
    property real held: 0

    signal moved(int temp)
    signal released

    implicitHeight: 44

    Behavior on shown {
        enabled: !area.pressed

        NumberAnimation {
            duration: Tokens.moveMs
            easing.type: Tokens.easeMove
        }
    }

    function tempAt(x: real): int {
        const f = Math.max(0, Math.min(1, x / Math.max(1, width)));
        return Math.max(from, Math.min(to, Math.round((from + f * (to - from)) / stepSize) * stepSize));
    }

    Repeater {
        model: root.count

        Rectangle {
            required property int index
            readonly property real f: (index + 0.5) / root.count
            // How close the bead is, so the ticks beside it rise like a magnifier
            readonly property real near: Math.max(0, 1 - Math.abs(f - root.shown) / 0.07)

            x: index * 6
            width: 1.5
            height: 10 + 8 * near
            radius: 0.75
            y: root.mid - height / 2
            color: Kelvin.at(root.from + f * (root.to - root.from))
            opacity: root.on ? 0.55 + 0.45 * near : 0.28

            Behavior on opacity {
                NumberAnimation {
                    duration: Tokens.fadeMs
                }
            }
        }
    }

    // The bead: a ring in the colour the screen has now
    Rectangle {
        x: Math.max(0, Math.min(root.width - width, root.shown * root.width - width / 2))
        y: root.mid - height / 2
        width: 12
        height: 12
        radius: 6
        color: Kelvin.at(root.from + root.shown * (root.to - root.from))
        border.width: 2
        border.color: Tokens.text
        opacity: root.on ? 1 : 0.5
        scale: area.pressed ? 1.15 : 1

        Behavior on scale {
            NumberAnimation {
                duration: Tokens.pressMs
                easing.type: Tokens.easePress
            }
        }
    }

    // A dot under each preset's temperature
    Repeater {
        model: root.marks

        delegate: Rectangle {
            required property int modelData

            x: (modelData - root.from) / Math.max(1, root.to - root.from) * root.width - width / 2
            y: root.mid + 18
            width: 4
            height: 4
            radius: 2
            color: Math.abs(modelData - root.value) < root.stepSize / 2 ? Tokens.text : Tokens.trackLine
        }
    }

    // What the pointer is over, above it
    Rectangle {
        visible: opacity > 0.01
        opacity: root.hoverTemp >= 0 ? 1 : 0
        x: Math.max(0, Math.min(root.width - width, (root.hoverTemp - root.from) / Math.max(1, root.to - root.from) * root.width - width / 2))
        y: 0
        width: hoverText.implicitWidth + 2 * Tokens.spaceMd
        height: hoverText.implicitHeight + Tokens.spaceXs
        radius: height / 2
        color: Tokens.surface
        border.width: 1
        border.color: Tokens.outlineHi

        Behavior on opacity {
            NumberAnimation {
                duration: Tokens.fadeMs
            }
        }

        Label {
            id: hoverText

            anchors.centerIn: parent
            text: root.hoverTemp + " K"
            font.pixelSize: Tokens.fsChip
        }
    }

    MouseArea {
        id: area

        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onPressed: mouse => {
            root.held = Math.max(0, Math.min(1, mouse.x / root.width));
            root.moved(root.tempAt(mouse.x));
        }
        onPositionChanged: mouse => {
            if (pressed) {
                root.held = Math.max(0, Math.min(1, mouse.x / root.width));
                root.moved(root.tempAt(mouse.x));
            }
        }
        onReleased: root.released()
        onWheel: wheel => {
            const d = wheel.angleDelta.y !== 0 ? wheel.angleDelta.y : wheel.angleDelta.x;
            root.moved(Math.max(root.from, Math.min(root.to, root.value + (d > 0 ? 1 : -1) * root.stepSize)));
            root.released();
        }
    }
}
