// The shell's ruler as a battery scale, empty to full. Ticks are lit up to the shown device's
// charge, brightening towards the needle, which carries the figure; the fill sweeps in when it
// appears and the last 15% are marked as low. Every other connected device that reports a battery stands
// as a taller tick at its own level, named under the pointer.
//   marks: [{ name, level (0..1) }]
import QtQuick
import qs.core

Item {
    id: root

    property var marks: []
    // Off where the card already says the figure, or has no need for the words under the ruler
    property bool labelled: true
    property bool captioned: true
    // Without the figure there is nothing above the needle, so everything moves up
    readonly property int lift: labelled ? 0 : 12
    // The level of the device the card is about, 0..1
    property real level: 0
    // What the needle and ticks show: it grows from 0 to `level`
    property real shown: 0

    readonly property int count: Math.max(1, Math.floor(width / 6))
    readonly property color tone: level <= 0.15 ? Tokens.critical : Tokens.accent
    readonly property int at: tickOf(shown)
    readonly property int hoveredTick: hover.hovered ? Math.max(0, Math.min(count - 1, Math.floor(hover.point.position.x / 6))) : -1
    // The device whose mark is under the pointer, if one is close
    readonly property var pointed: hoveredTick < 0 ? null : (marks.find(m => Math.abs(tickOf(m.level) - hoveredTick) <= 2) ?? null)

    function tickOf(value: real): int {
        return Math.round(Math.max(0, Math.min(1, value)) * (count - 1));
    }

    implicitHeight: 54 - lift - (captioned ? 0 : 14)

    Component.onCompleted: shown = Qt.binding(() => root.level)

    Behavior on shown {
        NumberAnimation {
            duration: Tokens.enterMs
            easing.type: Tokens.easeMove
        }
    }

    Repeater {
        model: root.count

        Rectangle {
            required property int index
            readonly property bool mark: root.marks.some(m => root.tickOf(m.level) === index)
            readonly property bool lit: index <= root.at
            // 0 at the left end to 1 at the needle
            readonly property real climb: root.at > 0 ? Math.min(1, index / root.at) : 1
            readonly property bool low: index <= root.tickOf(0.15)
            // Ticks near the needle and the pointer rise, as on the shell's other rulers
            readonly property real near: Math.max(1 - Math.abs(index - root.at) / 4, root.hoveredTick < 0 ? 0 : 1 - Math.abs(index - root.hoveredTick) / 4, 0)

            x: index * 6 + 1
            y: 38 - root.lift - height
            width: mark ? 3 : 1.5
            height: (mark ? 14 : 6) + (lit ? 8 * Math.pow(climb, 4) : 0) + 3 * near
            radius: width / 2
            color: lit ? Qt.alpha(root.tone, 0.35 + 0.6 * climb) : (mark ? Qt.alpha(Tokens.text, 0.55) : (low ? Qt.alpha(Tokens.critical, 0.4) : Tokens.rulerOff))

            Behavior on height {
                NumberAnimation {
                    duration: Tokens.fadeMs
                }
            }
        }
    }
    // A soft glow behind the needle
    Repeater {
        model: 3

        Rectangle {
            required property int index

            x: root.at * 6 + 2.5 - width / 2
            y: 28 - root.lift - height / 2
            width: 8 + index * 6
            height: 24 + index * 4
            radius: width / 2
            color: Qt.alpha(root.tone, 0.10 - index * 0.03)
        }
    }
    Rectangle {
        x: root.at * 6 + 1.5
        y: 16 - root.lift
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

    // The needle's head
    Rectangle {
        x: root.at * 6 + 2.5 - width / 2
        y: 14 - root.lift
        width: 6
        height: 6
        radius: 3
        color: Tokens.text
    }

    // The figure rides above the needle, kept inside the ruler's ends
    Label {
        visible: root.labelled
        x: Math.max(0, Math.min(root.width - width, root.at * 6 + 2.5 - width / 2))
        text: Math.round(root.shown * 100) + "%"
        color: root.tone
        font.pixelSize: Tokens.fsMeta
        font.weight: Font.DemiBold
        font.features: {
            "tnum": 1
        }
    }

    // What the level means, or the device under the pointer
    Caption {
        visible: root.captioned
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: parent.bottom
        color: root.pointed ? Tokens.text : (root.level <= 0.15 ? Tokens.critical : Tokens.dim)
        text: root.pointed ? root.pointed.name + "  " + Math.round(root.pointed.level * 100) + "%" : (root.level <= 0.15 ? "Charge soon" : (root.level < 0.4 ? "Running down" : (root.level < 0.9 ? "Good" : "Full")))
    }

    HoverHandler {
        id: hover
    }
}
