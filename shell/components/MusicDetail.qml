// The right pane of the music library, laid out like the clipboard's: the chosen thing with
// its cover, its name, a few facts, what else can be done with it, and under that the buttons
// it always has. Plain values only; it says what was pressed.
import QtQuick
import QtQuick.Layouts
import Quickshell.Widgets
import qs.core

ColumnLayout {
    id: root

    property string cover: ""
    property string title: ""
    property string sub: ""
    // [{ name, value }]
    property var facts: []
    // [{ id, label }], shown as pills
    property var actions: []
    // The main button's word
    property string playLabel: "Play"
    property string removeLabel: ""
    property bool canQueue: false

    signal picked(string id)
    signal playPressed
    signal queuePressed
    signal removePressed

    spacing: Tokens.spaceMd

    // Covers are square: as big a square as the room left over allows, in the middle
    Item {
        id: room

        Layout.fillWidth: true
        Layout.fillHeight: true

        ClippingRectangle {
            anchors.centerIn: parent
            width: Math.min(room.width, room.height)
            height: width
            radius: Tokens.rowR
            color: Tokens.field
            border.width: 1
            border.color: Tokens.outline

            Image {
                id: art

                anchors.fill: parent
                source: root.cover
                asynchronous: true
                fillMode: Image.PreserveAspectCrop
                opacity: status === Image.Ready ? 1 : 0

                Behavior on opacity {
                    NumberAnimation {
                        duration: Tokens.baseMs
                    }
                }
            }
            Label {
                anchors.centerIn: parent
                visible: art.status !== Image.Ready
                text: "♪"
                color: Tokens.dim
                font.pixelSize: Tokens.fsHuge
            }
        }
    }
    ColumnLayout {
        Layout.fillWidth: true
        spacing: 1

        Label {
            Layout.fillWidth: true
            text: root.title
            font.pixelSize: Tokens.fsTitle
            font.weight: Font.DemiBold
            elide: Text.ElideRight
        }
        Label {
            Layout.fillWidth: true
            text: root.sub
            color: Tokens.dim
            font.pixelSize: Tokens.fsMeta
            elide: Text.ElideRight
        }
    }
    RowLayout {
        Layout.fillWidth: true
        spacing: Tokens.spaceSm
        visible: root.facts.length > 0

        Repeater {
            model: root.facts

            delegate: FactTile {
                required property var modelData

                name: modelData.name
                value: modelData.value
            }
        }
    }
    Flow {
        Layout.fillWidth: true
        spacing: Tokens.spaceSm
        visible: root.actions.length > 0

        Repeater {
            model: root.actions

            delegate: Pill {
                required property var modelData

                text: modelData.label
                onClicked: root.picked(modelData.id)
            }
        }
    }
    RowLayout {
        Layout.fillWidth: true
        spacing: Tokens.spaceSm

        TextButton {
            visible: root.removeLabel !== ""
            glyph: Icons.trash
            text: root.removeLabel
            onClicked: root.removePressed()
        }
        Item {
            Layout.fillWidth: true
        }
        TextButton {
            visible: root.canQueue
            text: "Queue"
            onClicked: root.queuePressed()
        }
        TextButton {
            primary: true
            glyph: Icons.play
            text: root.playLabel
            onClicked: root.playPressed()
        }
    }
}
