// The card under the deck, one row: the wallpaper's name over where it stands, its resolution
// and size; then its main colours (click one to copy it), the favourite heart and the button
// that uses it.
// Plain values only; it says what was pressed.
import QtQuick
import QtQuick.Layouts
import qs.core

Rectangle {
    id: root

    property string name: ""
    property string note: ""
    property color noteColor: Tokens.dim
    property bool used: false
    property bool favourite: false
    property string resolution: ""
    property string size: ""
    property var colors: []

    signal favouriteClicked
    signal useClicked
    signal colorPicked(string color)

    implicitHeight: row.implicitHeight + 2 * Tokens.spaceMd
    radius: Tokens.rowR
    color: Tokens.well
    border.width: 1
    border.color: Tokens.outline

    RowLayout {
        id: row

        anchors.left: parent.left
        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
        anchors.leftMargin: Tokens.spaceLg
        anchors.rightMargin: Tokens.spaceLg
        spacing: Tokens.spaceLg

        ColumnLayout {
            Layout.fillWidth: true
            spacing: 2

            Label {
                Layout.fillWidth: true
                text: root.name
                elide: Text.ElideMiddle
                font.weight: Font.DemiBold
            }
            Row {
                Caption {
                    text: root.note
                    color: root.noteColor
                }
                Caption {
                    text: (root.resolution !== "" ? "  ·  " + root.resolution.replace("x", " × ") : "") + (root.size !== "" ? "  ·  " + root.size : "")
                }
            }
        }
        WallSwatches {
            colors: root.colors
            onPicked: color => root.colorPicked(color)
        }
        Chip {
            size: 30
            text: root.favourite ? "♥" : "♡"
            active: root.favourite
            underline: false
            onClicked: root.favouriteClicked()
        }
        TextButton {
            primary: !root.used
            text: root.used ? "In use" : "Use wallpaper"
            onClicked: root.useClicked()
        }
    }
}
