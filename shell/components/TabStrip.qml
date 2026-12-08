// A row of labels with a needle that glides under the chosen one.
import QtQuick
import qs.core

Item {
    id: root

    property var labels: []
    property int selected: 0

    signal picked(int index)

    implicitHeight: 28

    Rectangle {
        y: root.height - 1
        width: root.width
        height: 1
        color: Tokens.trackThin
    }

    Row {
        anchors.fill: parent

        Repeater {
            model: root.labels

            Item {
                required property int index
                required property string modelData

                width: root.width / Math.max(1, root.labels.length)
                height: root.height

                Label {
                    anchors.centerIn: parent
                    text: parent.modelData
                    font.pixelSize: Tokens.fsMeta
                    font.weight: root.selected === parent.index ? Font.DemiBold : Font.Normal
                    color: root.selected === parent.index ? Tokens.text : Tokens.dim

                    Behavior on color {
                        ColorAnimation {
                            duration: Tokens.fadeMs
                        }
                    }
                }
                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.picked(parent.index)
                }
            }
        }
    }

    // The needle
    Rectangle {
        y: root.height - 2
        width: 24
        height: 2
        radius: 1
        color: Tokens.accent
        x: (root.selected + 0.5) * (root.width / Math.max(1, root.labels.length)) - width / 2

        Behavior on x {
            NumberAnimation {
                duration: Tokens.moveMs
                easing.type: Tokens.easeMove
            }
        }
    }
}
