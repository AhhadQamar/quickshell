// The field links go into: a pill with a download arrow, lit in the accent while it has the
// keyboard, and a flash when something was added.
import QtQuick
import qs.core

Rectangle {
    id: root

    property alias text: input.text
    property alias field: input
    property string placeholder: ""

    // Every key press, before the field uses it (set event.accepted to keep it)
    signal keyPressed(var event)

    function flash(): void {
        glow.v = 1;
        fade.restart();
    }

    implicitHeight: Tokens.searchH + 2
    radius: height / 2
    color: Tokens.field
    border.width: 1
    border.color: input.activeFocus ? Qt.alpha(Tokens.accent, 0.6) : Tokens.outline

    Behavior on border.color {
        ColorAnimation {
            duration: Tokens.fadeMs
        }
    }

    Rectangle {
        anchors.fill: parent
        radius: parent.radius
        color: Qt.alpha(Tokens.accent, 0.2 * glow.v)
    }

    QtObject {
        id: glow

        property real v: 0
    }
    NumberAnimation {
        id: fade

        target: glow
        property: "v"
        to: 0
        duration: Tokens.sweepMs
        easing.type: Easing.OutCubic
    }

    Icon {
        x: 14
        anchors.verticalCenter: parent.verticalCenter
        text: Icons.download
        tint: input.activeFocus ? Tokens.accent : Tokens.dim
        font.pixelSize: Tokens.fsLg
    }

    TextInput {
        id: input

        anchors.fill: parent
        anchors.leftMargin: 42
        anchors.rightMargin: 16
        verticalAlignment: TextInput.AlignVCenter
        clip: true
        color: Tokens.text
        selectionColor: Qt.alpha(Tokens.accent, 0.4)
        selectedTextColor: Tokens.text
        font.family: Tokens.fontFamily
        font.pixelSize: Tokens.fsBody
        Keys.onPressed: event => root.keyPressed(event)
    }

    Label {
        anchors.left: parent.left
        anchors.leftMargin: 42
        anchors.verticalCenter: parent.verticalCenter
        visible: input.text.length === 0
        text: root.placeholder
        color: Tokens.dim
        opacity: 0.8
    }
}
