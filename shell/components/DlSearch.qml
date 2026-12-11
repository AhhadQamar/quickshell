// The search field: a pill with a magnifier at the left and, once something is typed, how many
// things matched at the right. It matches the add bar beside it in height and outline.
import QtQuick
import qs.core

Rectangle {
    id: root

    property alias text: input.text
    // The text field itself: the panel focuses it and attaches key handling to it
    property alias field: input
    property string placeholder: "Search"
    // Small dim text at the right end ("3 found")
    property string trailing: ""

    // Every key press, before the field uses it (set event.accepted to keep it)
    signal keyPressed(var event)

    implicitHeight: Tokens.searchH + 6
    radius: height / 2
    color: Tokens.field
    border.width: 1
    border.color: input.activeFocus ? Qt.alpha(Tokens.text, 0.3) : (hover.hovered ? Tokens.outlineHi : Tokens.outline)

    Behavior on border.color {
        ColorAnimation {
            duration: Tokens.fadeMs
        }
    }

    HoverHandler {
        id: hover
    }
    // A click anywhere on the pill (the icon too) starts typing
    TapHandler {
        onTapped: input.forceActiveFocus()
    }

    Icon {
        x: 16
        anchors.verticalCenter: parent.verticalCenter
        text: Icons.search
        tint: input.activeFocus || input.text !== "" ? Tokens.text : Tokens.dim
        font.pixelSize: Tokens.fsLg
    }

    TextInput {
        id: input

        anchors.fill: parent
        anchors.leftMargin: 46
        anchors.rightMargin: root.trailing !== "" ? count.width + 28 : 16
        verticalAlignment: TextInput.AlignVCenter
        Keys.onPressed: event => root.keyPressed(event)
        clip: true
        color: Tokens.text
        selectionColor: Qt.alpha(Tokens.text, 0.25)
        selectedTextColor: Tokens.text
        font.family: Tokens.fontFamily
        font.pixelSize: Tokens.fsBody
    }

    Label {
        anchors.left: parent.left
        anchors.leftMargin: 46
        anchors.verticalCenter: parent.verticalCenter
        visible: input.text.length === 0
        text: root.placeholder
        color: Tokens.dim
    }

    Label {
        id: count

        anchors.right: parent.right
        anchors.rightMargin: 16
        anchors.verticalCenter: parent.verticalCenter
        visible: root.trailing !== ""
        text: root.trailing
        color: Tokens.dim
        font.pixelSize: Tokens.fsMeta
    }
}
