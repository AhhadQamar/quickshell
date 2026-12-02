// A small light: dim when off; accent with a soft halo when on. `pulse()` gives it a
// quick flick (the search field does that on every key you type).
import QtQuick
import qs.core

Item {
    id: root

    property bool on: false
    property int size: 6

    function pulse(): void {
        kick.restart();
    }

    implicitWidth: size
    implicitHeight: size

    Rectangle {
        id: halo

        anchors.centerIn: parent
        width: root.size * 2.6
        height: width
        radius: width / 2
        color: Tokens.ledHalo
        opacity: root.on ? 1 : 0

        Behavior on opacity {
            NumberAnimation {
                duration: Tokens.baseMs
            }
        }
    }

    Rectangle {
        id: core

        anchors.fill: parent
        radius: width / 2
        color: root.on ? Tokens.accent : Tokens.trackLine

        Behavior on color {
            ColorAnimation {
                duration: Tokens.baseMs
            }
        }
    }

    SequentialAnimation {
        id: kick

        ParallelAnimation {
            NumberAnimation {
                target: halo
                property: "scale"
                to: 1.5
                duration: Tokens.pressMs
            }
            NumberAnimation {
                target: core
                property: "scale"
                to: 1.4
                duration: Tokens.pressMs
            }
        }
        ParallelAnimation {
            NumberAnimation {
                target: halo
                property: "scale"
                to: 1
                duration: Tokens.popMs
                easing.type: Tokens.easePop
            }
            NumberAnimation {
                target: core
                property: "scale"
                to: 1
                duration: Tokens.popMs
                easing.type: Tokens.easePop
            }
        }
    }
}
