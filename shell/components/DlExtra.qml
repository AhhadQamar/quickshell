// The line under the list: what is being done to a failed download's link, the video quality
// while a link is being written, or the clipboard's link on offer.
import QtQuick
import qs.core

Item {
    id: root

    // "relink" | "typing" | "clip"
    property string mode: "clip"
    property string relinkName: ""
    property string qualityText: ""
    property string clipText: ""

    signal qualityClicked
    signal clipClicked

    Label {
        visible: root.mode === "relink"
        anchors.verticalCenter: parent.verticalCenter
        width: parent.width
        text: "New link for " + root.relinkName + "  ·  keeps the partial file  ·  a copied cURL command works too"
        color: Tokens.dim
        font.pixelSize: Tokens.fsChip
        elide: Text.ElideMiddle
    }
    Row {
        visible: root.mode === "typing"
        anchors.verticalCenter: parent.verticalCenter
        spacing: Tokens.spaceMd

        TextButton {
            compact: true
            text: "Video: " + root.qualityText
            onClicked: root.qualityClicked()
        }
        Label {
            anchors.verticalCenter: parent.verticalCenter
            text: "Enter adds it  ·  Esc goes back to the list"
            color: Tokens.dim
            font.pixelSize: Tokens.fsChip
        }
    }
    Row {
        visible: root.mode === "clip"
        anchors.verticalCenter: parent.verticalCenter
        spacing: Tokens.spaceLg

        TextButton {
            compact: true
            primary: true
            text: "Add the copied link"
            onClicked: root.clipClicked()
        }
        Label {
            anchors.verticalCenter: parent.verticalCenter
            width: 380
            text: root.clipText.replace(/\s+/g, " ")
            color: Tokens.dim
            font.pixelSize: Tokens.fsChip
            elide: Text.ElideMiddle
        }
    }
}
