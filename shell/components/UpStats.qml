// A row of small facts about the running system: a quiet name over a value.
//   stats: [{ name, value }]
import QtQuick
import QtQuick.Layouts
import qs.core

RowLayout {
    id: root

    property var stats: []

    spacing: Tokens.spaceMd
    uniformCellSizes: true

    Repeater {
        model: root.stats

        Card {
            id: tile

            required property var modelData

            Caption {
                Layout.leftMargin: Tokens.spaceSm
                text: tile.modelData.name
            }
            Label {
                Layout.fillWidth: true
                Layout.leftMargin: Tokens.spaceSm
                text: tile.modelData.value
                elide: Text.ElideRight
                font.pixelSize: Tokens.fsLg
                font.weight: Font.DemiBold
            }
        }
    }
}
