// The main colours of a picture, as a row of small dots. The dots stay and change colour when the
// picture does, and a picture with fewer colours leaves the rest out.
import QtQuick
import qs.core

Row {
    id: root

    // ["#rrggbb", ...]
    property var colors: []

    // A dot was clicked
    signal picked(string color)

    spacing: Tokens.spaceMd

    Repeater {
        model: 5

        Rectangle {
            required property int index
            readonly property string tint: root.colors[index] ?? ""

            width: 16
            height: 16
            radius: 8
            visible: tint !== ""
            color: tint !== "" ? tint : "transparent"
            border.width: 1
            border.color: Qt.alpha(Tokens.text, 0.28)

            MouseArea {
                anchors.fill: parent
                anchors.margins: -3
                cursorShape: Qt.PointingHandCursor
                onClicked: root.picked(parent.tint)
            }

            Behavior on color {
                ColorAnimation {
                    duration: Tokens.moveMs
                }
            }
        }
    }
}
