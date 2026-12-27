// A level you can drag: the thin bar the Bluetooth battery uses, with a round knob.
// `level` is 0..1; it only says where it was dragged or scrolled to.
import QtQuick
import qs.core

Item {
    id: root

    property real level: 0
    property bool muted: false
    readonly property real shown: Math.max(0, Math.min(1, level))

    signal moved(real value)

    implicitHeight: 18

    Rectangle {
        anchors.verticalCenter: parent.verticalCenter
        width: parent.width
        height: 6
        radius: 3
        color: Tokens.strongFill

        Rectangle {
            width: knob.x + knob.width / 2
            height: parent.height
            radius: parent.radius
            color: root.muted ? Qt.alpha(Tokens.text, 0.2) : Qt.alpha(Tokens.accent, 0.75)
        }
    }
    Rectangle {
        id: knob

        x: (root.width - width) * root.shown
        anchors.verticalCenter: parent.verticalCenter
        width: area.pressed ? 18 : (area.containsMouse ? 16 : 14)
        height: width
        radius: width / 2
        color: root.muted ? Tokens.dim : Tokens.text

        Behavior on width {
            NumberAnimation {
                duration: Tokens.pressMs
            }
        }
        // Keys and the wheel glide; a drag must not lag behind the pointer
        Behavior on x {
            enabled: !area.pressed

            NumberAnimation {
                duration: Tokens.moveMs
                easing.type: Tokens.easeMove
            }
        }
    }
    MouseArea {
        id: area

        function send(x: real): void {
            root.moved(Math.max(0, Math.min(1, (x - knob.width / 2) / (root.width - knob.width))));
        }

        anchors.fill: parent
        anchors.topMargin: -Tokens.spaceSm
        anchors.bottomMargin: -Tokens.spaceSm
        preventStealing: true
        hoverEnabled: true
        // Scrolling over a bar changes that bar, five points a notch
        onWheel: wheel => root.moved(Math.max(0, Math.min(1, root.shown + (wheel.angleDelta.y > 0 ? 0.05 : -0.05))))
        cursorShape: Qt.PointingHandCursor
        onPressed: mouse => send(mouse.x)
        // With hover on, this also fires for a pointer merely passing over: only a held button drags
        onPositionChanged: mouse => {
            if (pressed)
                send(mouse.x);
        }
    }
}
