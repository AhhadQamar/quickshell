// A small accent pill that grows in while `shown` and folds away when it is not ("Today" in the
// calendar, which appears when you are away from the current month).
import QtQuick
import qs.core

Rectangle {
    id: chip

    property string text: ""
    property bool shown: false
    property real presence: shown ? 1 : 0

    signal clicked

    visible: width > 0.5
    clip: true
    implicitHeight: 22
    implicitWidth: (caption.implicitWidth + 18) * presence
    radius: height / 2
    antialiasing: true
    opacity: presence
    scale: tap.pressed ? 0.92 : 1
    color: hover.hovered ? Qt.alpha(Tokens.accent, 0.26) : Qt.alpha(Tokens.accent, 0.16)

    Behavior on presence {
        NumberAnimation {
            duration: Tokens.baseMs
            easing.type: Tokens.easeMove
        }
    }
    Behavior on color {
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
        id: caption

        anchors.centerIn: parent
        text: chip.text
        color: Tokens.accent
        font.pixelSize: Tokens.fsChip
        font.weight: Font.Medium
    }

    TapHandler {
        id: tap

        onTapped: chip.clicked()
    }
    HoverHandler {
        id: hover

        cursorShape: Qt.PointingHandCursor
    }
}
