// Where the time went, by category: one segmented bar and a legend under it.
import QtQuick
import qs.core

Column {
    id: root

    // [{ frac, color, name, time }]
    property var segments: []

    spacing: Tokens.spaceMd
    visible: segments.length > 0

    Row {
        id: bar

        width: parent.width
        spacing: 2

        Repeater {
            model: root.segments

            delegate: Rectangle {
                required property var modelData

                width: Math.max(4, (bar.width - (root.segments.length - 1) * bar.spacing) * modelData.frac)
                height: 5
                radius: 2
                color: modelData.color

                Behavior on width {
                    NumberAnimation {
                        duration: Tokens.moveMs
                        easing.type: Tokens.easeMove
                    }
                }
            }
        }
    }

    Flow {
        width: parent.width
        spacing: Tokens.spaceXl

        Repeater {
            model: root.segments

            delegate: Row {
                required property var modelData

                spacing: Tokens.spaceSm

                Rectangle {
                    anchors.verticalCenter: parent.verticalCenter
                    width: 7
                    height: 7
                    radius: 3.5
                    color: parent.modelData.color
                }
                Label {
                    text: parent.modelData.name
                    font.pixelSize: Tokens.fsMeta
                }
                Label {
                    text: parent.modelData.time
                    color: Tokens.dim
                    font.pixelSize: Tokens.fsMeta
                }
            }
        }
    }
}
