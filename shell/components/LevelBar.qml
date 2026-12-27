// A level you can drag: the thin bar the Bluetooth battery uses, with a round knob.
// `level` is 0..1; it only says where it was dragged to.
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
        width: area.pressed ? 16 : 14
        height: width
        radius: width / 2
        color: root.muted ? Tokens.dim : Tokens.text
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
        cursorShape: Qt.PointingHandCursor
        onPressed: mouse => send(mouse.x)
        onPositionChanged: mouse => send(mouse.x)
    }
}
