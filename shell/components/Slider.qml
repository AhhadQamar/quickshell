// A horizontal slider drawn as a ruler, like the ones in the bar: fine ticks that
// light up to the value, and a bright needle at the value. Ticks near the pointer
// rise a little. Emits moved(value) while it is dragged; the owner sets `value` so
// it follows the real state. The picture glides to a new value, but stays on the
// pointer while it is held.
import QtQuick
import qs.core

Item {
    id: root

    // The lit ticks' colour, and a lower build for panels that stack several
    property color tint: Tokens.accent
    property bool compact: false
    property real value: 0
    property real from: 0
    property real to: 1
    readonly property real frac: to > from ? Math.max(0, Math.min(1, (value - from) / (to - from))) : 0

    // Where the pointer is, as a fraction, while it is held
    property real held: 0
    // What is drawn
    property real shown: area.pressed ? held : frac
    readonly property int count: Math.max(1, Math.floor(width / 6))
    // The pointer's x, or far away when it is not over the slider
    readonly property real pointerX: area.containsMouse || area.pressed ? area.mouseX : -1000

    signal moved(real value)

    implicitHeight: compact ? 18 : 24
    opacity: enabled ? 1 : 0.5

    Behavior on shown {
        enabled: !area.pressed

        NumberAnimation {
            duration: Tokens.fadeMs
            easing.type: Tokens.easeMove
        }
    }

    Repeater {
        model: root.count

        Rectangle {
            required property int index
            readonly property real centre: index * 6 + 0.75
            // 0..1: how close the pointer is, so nearby ticks rise like a magnifier
            readonly property real near: Math.max(0, 1 - Math.abs(centre - root.pointerX) / 30)

            x: index * 6
            width: 1.5
            height: (root.compact ? 6 : 8) + (root.compact ? 3 : 5) * near
            radius: 0.75
            anchors.verticalCenter: parent.verticalCenter
            color: (index + 0.5) / root.count <= root.shown ? root.tint : Tokens.rulerOff
        }
    }

    // The needle
    Rectangle {
        x: Math.max(0, Math.min(root.width - width, root.shown * root.width - width / 2))
        width: 2
        height: (area.pressed ? 22 : 18) - (root.compact ? 6 : 0)
        radius: 1
        anchors.verticalCenter: parent.verticalCenter
        color: Tokens.text

        Behavior on height {
            NumberAnimation {
                duration: Tokens.pressMs
                easing.type: Tokens.easePress
            }
        }
    }

    MouseArea {
        id: area

        function set(mx: real): void {
            const f = Math.max(0, Math.min(1, mx / Math.max(1, root.width)));
            root.held = f;
            root.moved(root.from + f * (root.to - root.from));
        }

        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onPressed: mouse => set(mouse.x)
        onPositionChanged: mouse => {
            if (pressed)
                set(mouse.x);
        }
    }
}
