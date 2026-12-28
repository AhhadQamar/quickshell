// The shell's ruler as a battery scale, 0 to 100. Ticks are lit up to the shown device's
// charge with the needle on it; every other connected device that reports a battery stands
// as a taller tick at its own level, named under the pointer.
//   marks: [{ name, level (0..1) }]
import QtQuick
import qs.core

Item {
    id: root

    property var marks: []
    // The level of the device the card is about, 0..1
    property real level: 0

    readonly property int count: Math.max(1, Math.floor(width / 6))
    readonly property color tone: level <= 0.15 ? Tokens.critical : Tokens.accent
    readonly property int at: tickOf(level)
    readonly property int hoveredTick: hover.hovered ? Math.max(0, Math.min(count - 1, Math.floor(hover.point.position.x / 6))) : -1
    // The device whose mark is under the pointer, if one is close
    readonly property var pointed: hoveredTick < 0 ? null : (marks.find(m => Math.abs(tickOf(m.level) - hoveredTick) <= 2) ?? null)

    function tickOf(value: real): int {
        return Math.round(Math.max(0, Math.min(1, value)) * (count - 1));
    }

    implicitHeight: 40

    Repeater {
        model: root.count

        Rectangle {
            required property int index
            readonly property bool mark: root.marks.some(m => root.tickOf(m.level) === index)
            readonly property bool lit: index <= root.at
            // Ticks near the needle and the pointer rise, as on the shell's other rulers
            readonly property real near: Math.max(1 - Math.abs(index - root.at) / 4, root.hoveredTick < 0 ? 0 : 1 - Math.abs(index - root.hoveredTick) / 4, 0)

            x: index * 6 + 1
            y: 22 - height
            width: mark ? 3 : 1.5
            height: (mark ? 14 : (index % 5 === 0 ? 9 : 6)) + 4 * near
            radius: width / 2
            color: lit ? Qt.alpha(root.tone, 0.8) : (mark ? Qt.alpha(Tokens.text, 0.55) : Tokens.rulerOff)

            Behavior on height {
                NumberAnimation {
                    duration: Tokens.fadeMs
                }
            }
        }
    }
    Rectangle {
        x: root.at * 6 + 1.5
        width: 2
        height: 24
        radius: 1
        color: Tokens.text

        Behavior on x {
            NumberAnimation {
                duration: Tokens.moveMs
                easing.type: Tokens.easeMove
            }
        }
    }

    Caption {
        anchors.left: parent.left
        anchors.bottom: parent.bottom
        text: "0"
    }
    Caption {
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: parent.bottom
        color: root.pointed ? Tokens.text : Tokens.dim
        text: root.pointed ? root.pointed.name + "  " + Math.round(root.pointed.level * 100) + "%" : "Battery"
    }
    Caption {
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        text: "100"
    }

    HoverHandler {
        id: hover
    }
}
