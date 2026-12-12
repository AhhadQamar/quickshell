// The foot of the lock, bottom left: the greeting in two lines (the words quiet, the name large) and
// what is going on, in words, after a short bar in the marker's colour so the line answers the marker.
import QtQuick
import qs.core

Column {
    id: foot

    // "Good evening, licht": split at the comma
    property string greeting: ""
    property string status: ""
    property bool statusIsError: false
    property bool succeeded: false
    property int clockSize: 120
    property color tone: Tokens.accent
    property color soft: Tokens.dim
    readonly property int cut: greeting.indexOf(", ")
    readonly property string lead: cut >= 0 ? greeting.substring(0, cut) : ""
    readonly property string name: cut >= 0 ? greeting.substring(cut + 2) : greeting

    spacing: Tokens.spaceXs

    Label {
        visible: foot.lead !== ""
        text: foot.lead
        color: foot.soft
        font.pixelSize: Math.max(Tokens.fsXl, Math.round(foot.clockSize * 0.09))
        font.letterSpacing: 1
    }
    Label {
        text: foot.name
        font.pixelSize: Math.max(Tokens.fsDisplay, Math.round(foot.clockSize * 0.26))
        font.weight: Font.Medium
        font.letterSpacing: -0.5
    }

    Item {
        width: 1
        height: Tokens.spaceLg
    }

    Row {
        spacing: Tokens.spaceLg

        Rectangle {
            anchors.verticalCenter: parent.verticalCenter
            width: 2
            height: 16
            radius: 1
            color: foot.tone

            Behavior on color {
                ColorAnimation {
                    duration: Tokens.moveMs
                }
            }
        }
        Label {
            id: line

            text: foot.status
            color: foot.statusIsError ? Tokens.critical : (foot.succeeded ? Tokens.text : foot.soft)
            font.pixelSize: Tokens.fsBody
            onTextChanged: fade.restart()

            NumberAnimation {
                id: fade

                target: line
                property: "opacity"
                from: 0.3
                to: 1
                duration: Tokens.moveMs
                easing.type: Tokens.easeMove
            }

            Behavior on color {
                ColorAnimation {
                    duration: Tokens.baseMs
                }
            }
        }
    }
}
