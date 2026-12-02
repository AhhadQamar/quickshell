// The rounded search field.
import QtQuick
import qs.core

Rectangle {
    id: root

    property alias text: input.text
    // The text field itself: surfaces focus it and attach key handling to it
    property alias field: input

    // Every key press in the field, before the field uses it (set event.accepted to keep it)
    signal keyPressed(var event)
    property string placeholder: "Search"
    // An LED at the left end, lit while there is text; it flicks on every key
    property bool led: false
    // Small dim text at the right end ("12 / 140")
    property string trailing: ""
    readonly property int lead: led ? 32 : 14

    implicitHeight: Tokens.searchH
    radius: height / 2
    color: Tokens.field
    border.width: 1
    border.color: Tokens.outline

    TextInput {
        id: input
        anchors.fill: parent
        anchors.leftMargin: root.lead
        anchors.rightMargin: root.trailing !== "" ? count.width + 24 : 14
        verticalAlignment: TextInput.AlignVCenter
        Keys.onPressed: event => root.keyPressed(event)
        clip: true
        color: Tokens.text
        font.family: Tokens.fontFamily
        font.pixelSize: Tokens.fsBody
    }

    Label {
        anchors.left: parent.left
        anchors.leftMargin: root.lead
        anchors.verticalCenter: parent.verticalCenter
        visible: input.text.length === 0
        text: root.placeholder
        color: Tokens.dim
    }

    Led {
        id: led

        visible: root.led
        x: 14
        anchors.verticalCenter: parent.verticalCenter
        on: input.text.length > 0
    }

    Connections {
        target: input

        function onTextChanged(): void {
            if (root.led)
                led.pulse();
        }
    }

    Label {
        id: count

        anchors.right: parent.right
        anchors.rightMargin: 14
        anchors.verticalCenter: parent.verticalCenter
        visible: root.trailing !== ""
        text: root.trailing
        color: Tokens.dim
        font.pixelSize: Tokens.fsCaption
        font.letterSpacing: 0.8
    }
}
