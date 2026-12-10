// One group of the shortcut sheet: its title, then a line per shortcut (the keys as caps, and
// what they do).
import QtQuick
import qs.core

Column {
    id: root

    property string title: ""
    // [{ "k": ["Ctrl", "P"], "d": "Pause" }, ...]
    property var items: []

    spacing: 4

    Label {
        bottomPadding: 4
        text: root.title
        color: Tokens.accent
        opacity: 0.9
        font.pixelSize: Tokens.fsChip
        font.bold: true
    }

    Repeater {
        model: root.items

        Row {
            required property var modelData

            height: 22
            spacing: Tokens.spaceMd

            Row {
                width: 108
                height: parent.height
                spacing: 3

                Repeater {
                    model: modelData.k

                    KeyCap {
                        required property string modelData

                        anchors.verticalCenter: parent.verticalCenter
                        label: modelData
                    }
                }
            }
            Label {
                height: parent.height
                width: root.width - 108 - Tokens.spaceMd
                verticalAlignment: Text.AlignVCenter
                text: modelData.d
                opacity: 0.85
                font.pixelSize: Tokens.fsChip
                elide: Text.ElideRight
            }
        }
    }
}
