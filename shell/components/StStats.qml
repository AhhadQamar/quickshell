// A row of small facts under the apps: a value and what it is, split by hairlines.
import QtQuick
import qs.core

Item {
    id: root

    // [{ v, k }]
    property var tiles: []

    implicitHeight: 48

    Repeater {
        model: root.tiles

        delegate: Item {
            id: tile

            required property var modelData
            required property int index

            x: index * width
            width: root.width / Math.max(1, root.tiles.length)
            height: root.height

            Column {
                anchors.centerIn: parent
                width: parent.width - 2 * Tokens.spaceMd
                spacing: 2

                Label {
                    width: parent.width
                    horizontalAlignment: Text.AlignHCenter
                    text: tile.modelData.v
                    elide: Text.ElideRight
                    font.weight: Font.Medium
                    font.pixelSize: Tokens.fsLg
                }
                Label {
                    width: parent.width
                    horizontalAlignment: Text.AlignHCenter
                    text: tile.modelData.k
                    elide: Text.ElideRight
                    color: Tokens.dim
                    font.pixelSize: Tokens.fsCaption
                }
            }
            FadeRule {
                visible: tile.index > 0
                anchors.top: parent.top
                anchors.bottom: parent.bottom
            }
        }
    }
}
