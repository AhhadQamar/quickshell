// The field links go into: a pill at the bottom of the panel with a download arrow, outlined
// in a lighter line while it has the keyboard, and a flash when something was added. The line
// above it (DlExtra) offers the copied link and the video quality.
import QtQuick
import qs.core

Rectangle {
    id: root

    property alias text: input.text
    property alias field: input
    property string placeholder: ""
    // The text is the new link of a failed download
    property bool relink: false

    // Every key press, before the field uses it (set event.accepted to keep it)
    signal keyPressed(var event)

    function flash(): void {
        glow.v = 1;
        fade.restart();
    }

    // As tall as the text needs, up to a few lines
    readonly property real wantH: Math.min(104, Math.max(Tokens.searchH + 6, input.contentHeight + 20))
    implicitHeight: Tokens.searchH + 6
    radius: height / 2
    color: Tokens.field
    border.width: 1
    border.color: input.activeFocus || relink ? Qt.alpha(Tokens.text, 0.3) : (hover.hovered ? Tokens.outlineHi : Tokens.outline)

    Behavior on border.color {
        ColorAnimation {
            duration: Tokens.fadeMs
        }
    }

    Rectangle {
        anchors.fill: parent
        radius: parent.radius
        color: Qt.alpha(Tokens.ok, 0.18 * glow.v)
    }

    HoverHandler {
        id: hover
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
        x: 16
        anchors.verticalCenter: parent.verticalCenter
        text: root.relink ? Icons.link : Icons.download
        tint: input.activeFocus || root.relink ? Tokens.text : Tokens.dim
        font.pixelSize: Tokens.fsLg
    }

    // Long links and cURL commands wrap; pasted lines become one line of separate links
    TextEdit {
        id: input

        anchors.left: parent.left
        anchors.leftMargin: 46
        anchors.right: parent.right
        anchors.rightMargin: 18
        anchors.verticalCenter: parent.verticalCenter
        height: Math.min(contentHeight, 84)
        wrapMode: TextEdit.WrapAnywhere
        clip: true
        color: Tokens.text
        selectionColor: Qt.alpha(Tokens.text, 0.25)
        selectedTextColor: Tokens.text
        font.family: Tokens.fontFamily
        font.pixelSize: Tokens.fsBody
        onTextChanged: if (text.indexOf("\n") >= 0)
            text = text.replace(/\r?\n/g, " ")
        Keys.onPressed: event => root.keyPressed(event)
    }

    Label {
        anchors.left: parent.left
        anchors.leftMargin: 46
        anchors.right: parent.right
        anchors.rightMargin: 18
        anchors.verticalCenter: parent.verticalCenter
        visible: input.text.length === 0
        text: root.placeholder
        color: Tokens.dim
        elide: Text.ElideRight
    }
}
