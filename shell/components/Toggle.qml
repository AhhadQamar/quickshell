// An on/off switch: a pill with a knob that slides across. It only shows `on` and says
// when it was clicked; the owner changes the state.
import QtQuick
import qs.core

Rectangle {
    id: root

    property bool on: false

    signal clicked

    implicitWidth: 34
    implicitHeight: 18
    radius: height / 2
    color: on ? Tokens.accent : Tokens.strongFill

    Behavior on color {
        ColorAnimation {
            duration: Tokens.fadeMs
        }
    }

    Rectangle {
        x: root.on ? parent.width - width - 2 : 2
        anchors.verticalCenter: parent.verticalCenter
        width: parent.height - 4
        height: width
        radius: width / 2
        color: root.on ? Tokens.onAccent : Tokens.dim

        Behavior on x {
            NumberAnimation {
                duration: Tokens.moveMs
                easing.type: Tokens.easeMove
            }
        }
    }

    MouseArea {
        anchors.fill: parent
        anchors.margins: -Tokens.spaceSm
        cursorShape: Qt.PointingHandCursor
        onClicked: root.clicked()
    }
}
