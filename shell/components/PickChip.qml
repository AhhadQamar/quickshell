// A small pill to choose from: a timer length, a Pomodoro phase or an alarm. `selected` tints it
// in `tone`, `done` shows a tick instead of the text, `faint` dims an alarm that is off.
import QtQuick
import qs.core

Rectangle {
    id: chip

    property string text: ""
    property bool selected: false
    // An alarm that is off
    property bool faint: false
    property bool done: false
    property color tone: Tokens.accent

    signal clicked

    implicitHeight: 24
    implicitWidth: Math.max(30, label.implicitWidth + 16)
    radius: height / 2
    antialiasing: true
    scale: chipTap.pressed ? 0.94 : 1
    color: selected ? Qt.alpha(tone, Tokens.tintAlpha) : (chipHover.hovered ? Tokens.hoverFill : Tokens.well)
    border.width: 1
    border.color: selected ? Qt.alpha(tone, 0.8) : Tokens.outline

    Behavior on color {
        ColorAnimation {
            duration: Tokens.fadeMs
        }
    }
    Behavior on border.color {
        ColorAnimation {
            duration: Tokens.fadeMs
        }
    }
    Behavior on scale {
        NumberAnimation {
            duration: Tokens.pressMs
            easing.type: Tokens.easePress
        }
    }

    Label {
        id: label

        anchors.centerIn: parent
        text: chip.done ? Icons.check : chip.text
        opacity: chip.faint ? 0.5 : 1
        color: chip.selected || chip.done ? chip.tone : Tokens.text
        font.pixelSize: Tokens.fsChip
        font.bold: chip.selected
        font.family: chip.done ? Tokens.iconFont : Tokens.fontFamily
    }

    TapHandler {
        id: chipTap

        onTapped: chip.clicked()
    }
    HoverHandler {
        id: chipHover

        cursorShape: Qt.PointingHandCursor
    }
}
