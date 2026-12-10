// The tab line of the downloads panel: tabs as plain text with a hairline under the open one,
// a note in the middle (the tooltip of whatever is under the pointer), and round tool buttons.
import QtQuick
import qs.core

Item {
    id: root

    property var labels: []
    property int selected: 0
    // The note in the middle
    property string note: ""
    // Buttons: {glyph, on, tip, go}
    property var tools: []
    property bool helpOn: false

    signal picked(int index)
    signal helpToggled
    signal tipped(string text)

    Row {
        id: tabRow

        spacing: 16

        // Counted, not listed: the labels are rebuilt on every poll, and rebuilding the tabs
        // under the pointer would make them flicker
        Repeater {
            id: tabs

            model: root.labels.length

            Item {
                id: tab

                required property int index
                readonly property bool open: root.selected === index

                // "Active 2": the name, and the count dimmer beside it
                readonly property var parts: /^(.*\S)\s+(\d+)$/.exec(root.labels[index] ?? "") ?? [root.labels[index], root.labels[index], ""]

                width: name.implicitWidth + (parts[2] !== "" ? count.implicitWidth + Tokens.spaceSm : 0)
                height: root.height

                Label {
                    id: name

                    anchors.verticalCenter: parent.verticalCenter
                    text: tab.parts[1]
                    color: tab.open || hover.hovered ? Tokens.text : Tokens.dim
                    font.pixelSize: Tokens.fsBody

                    Behavior on color {
                        ColorAnimation {
                            duration: Tokens.fadeMs
                        }
                    }
                }
                Label {
                    id: count

                    anchors.left: name.right
                    anchors.leftMargin: Tokens.spaceSm
                    anchors.verticalCenter: parent.verticalCenter
                    text: tab.parts[2]
                    color: Tokens.dim
                    opacity: tab.open ? 0.9 : 0.6
                    font.pixelSize: Tokens.fsChip
                }
                HoverHandler {
                    id: hover

                    cursorShape: Qt.PointingHandCursor
                }
                TapHandler {
                    onTapped: root.picked(tab.index)
                }
            }
        }
    }

    // The line under the open tab slides to the next one
    Rectangle {
        readonly property Item at: {
            tabs.count;
            return tabs.itemAt(root.selected);
        }

        x: at ? at.x : 0
        y: root.height - 1
        width: at ? at.width : 0
        height: 1
        radius: 0.5
        color: Tokens.text
        opacity: 0.85

        Behavior on x {
            NumberAnimation {
                duration: Tokens.moveMs
                easing.type: Tokens.easeMove
            }
        }
        Behavior on width {
            NumberAnimation {
                duration: Tokens.moveMs
                easing.type: Tokens.easeMove
            }
        }
    }

    Label {
        anchors.left: tabRow.right
        anchors.leftMargin: 14
        anchors.right: toolRow.left
        anchors.rightMargin: 10
        anchors.verticalCenter: parent.verticalCenter
        horizontalAlignment: Text.AlignRight
        text: root.note
        color: Tokens.dim
        font.pixelSize: Tokens.fsChip
        elide: Text.ElideRight
    }

    Row {
        id: toolRow

        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
        spacing: 2

        Repeater {
            model: root.tools.length

            IconButton {
                required property int index
                readonly property var spec: root.tools[index]

                glyph: spec.glyph
                on: spec.on
                tip: spec.tip
                onClicked: spec.go()
                onHoveredChanged: root.tipped(hovered ? tip : "")
            }
        }
        IconButton {
            glyph: "?"
            on: root.helpOn
            tip: "Keys"
            onClicked: root.helpToggled()
            onHoveredChanged: root.tipped(hovered ? tip : "")
        }
    }
}
