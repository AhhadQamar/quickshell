// The card under the deck: the wallpaper's name and where it stands, the favourite heart and
// the button that uses it, then a few facts and its main colours (click one to copy it).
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

    implicitHeight: col.implicitHeight + 2 * Tokens.spaceLg
    radius: Tokens.rowR
    color: Tokens.well
    border.width: 1
    border.color: Tokens.outline

    ColumnLayout {
        id: col

        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        anchors.margins: Tokens.spaceLg
        spacing: Tokens.spaceMd

        RowLayout {
            Layout.fillWidth: true
            spacing: Tokens.spaceMd

            ColumnLayout {
                Layout.fillWidth: true
                spacing: 1

                Label {
                    Layout.fillWidth: true
                    text: root.name
                    elide: Text.ElideMiddle
                    font.pixelSize: Tokens.fsReadoutSm
                    font.weight: Font.Light
                }
                Caption {
                    text: root.note
                    color: root.noteColor
                }
            }
            Chip {
                size: 30
                text: root.favourite ? "♥" : "♡"
                active: root.favourite
                onClicked: root.favouriteClicked()
            }
            TextButton {
                primary: !root.used
                text: root.used ? "In use" : "Use wallpaper"
                onClicked: root.useClicked()
            }
        }
        RowLayout {
            Layout.fillWidth: true
            spacing: Tokens.spaceSm

            FactTile {
                name: "Resolution"
                value: root.resolution !== "" ? root.resolution.replace("x", " × ") : "Unknown"
            }
            FactTile {
                name: "Size"
                value: root.size !== "" ? root.size : "Unknown"
            }
            Rectangle {
                Layout.fillWidth: true
                Layout.fillHeight: true
                Layout.preferredWidth: 1
                radius: Tokens.rowR
                color: Tokens.fill

                WallSwatches {
                    anchors.centerIn: parent
                    colors: root.colors
                    onPicked: color => root.colorPicked(color)
                }
            }
        }
    }
}
