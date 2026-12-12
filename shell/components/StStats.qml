// A row of small facts under the apps: a value and what it is.
import QtQuick
import qs.core

Row {
    id: root

    // [{ v, k }]
    property var tiles: []

    spacing: Tokens.spaceMd

    Repeater {
        model: root.tiles

        delegate: Rectangle {
            required property var modelData

            width: (root.width - (root.tiles.length - 1) * root.spacing) / Math.max(1, root.tiles.length)
            height: 52
            radius: Tokens.rowR
            color: Tokens.well

            Column {
                anchors.centerIn: parent
                width: parent.width - 2 * Tokens.spaceMd
                spacing: 2

                Label {
                    width: parent.width
                    horizontalAlignment: Text.AlignHCenter
                    text: parent.parent.modelData.v
                    elide: Text.ElideRight
                    font.weight: Font.Medium
                }
                Label {
                    width: parent.width
                    horizontalAlignment: Text.AlignHCenter
                    text: parent.parent.modelData.k
                    elide: Text.ElideRight
                    color: Tokens.dim
                    font.pixelSize: Tokens.fsCaption
                }
            }
        }
    }
}
