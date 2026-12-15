// The text button of the clock and calendar panels: a pill resting on the card's well.
//   primary   accent tint and an accent label
//   danger    red tint and a red label
//   compact   the shorter height used on rows
//   glyph     an icon from Icons.qml before the label (alone if there is no text)
import QtQuick
import qs.core

Rectangle {
    id: btn

    property string text: ""
    property string glyph: ""
    property bool primary: false
    property bool danger: false
    property bool compact: false
    readonly property bool hovered: hover.hovered

    signal clicked

    opacity: enabled ? 1 : 0.4
    implicitHeight: compact ? Tokens.buttonCompact : Tokens.buttonH
    implicitWidth: inner.implicitWidth + (text === "" && glyph !== "" ? implicitHeight : Tokens.buttonPad)
    radius: height / 2
    antialiasing: true
    scale: tap.pressed ? 0.97 : 1
    color: danger ? Qt.alpha(Tokens.critical, hovered ? 0.32 : 0.22) : (primary ? Qt.alpha(Tokens.accent, hovered ? 0.32 : 0.22) : (hovered ? Tokens.hoverFill : Tokens.well))

    Behavior on color {
        ColorAnimation {
            duration: Tokens.baseMs
        }
    }
    Behavior on scale {
        NumberAnimation {
            duration: Tokens.pressMs
            easing.type: Tokens.easePress
        }
    }

    Row {
        id: inner

        anchors.centerIn: parent
        spacing: Tokens.spaceSm + 2

        Label {
            anchors.verticalCenter: parent.verticalCenter
            visible: btn.glyph !== ""
            text: btn.glyph
            color: btn.danger ? Tokens.critical : (btn.primary ? Tokens.accent : (btn.hovered ? Tokens.text : Tokens.dim))
            font.family: Tokens.iconFont
            font.pixelSize: btn.text === "" ? Tokens.fsXl - 1 : Tokens.fsBody
        }
        Label {
            id: label

            anchors.verticalCenter: parent.verticalCenter
            visible: btn.text !== ""
            text: btn.text
            color: btn.danger ? Tokens.critical : (btn.primary ? Tokens.accent : Tokens.text)
            font.pixelSize: Tokens.fsChip
            font.bold: btn.primary || btn.danger
        }
    }

    HoverHandler {
        id: hover

        cursorShape: Qt.PointingHandCursor
    }
    TapHandler {
        id: tap

        onTapped: btn.clicked()
    }
}
