// The main colours of a picture, as a row of small dots. The dots stay and change colour when the
// picture does, and a picture with fewer colours leaves the rest out.
import QtQuick
import qs.core

Row {
    id: root

    // ["#rrggbb", ...]
    property var colors: []

    spacing: Tokens.spaceMd

    Repeater {
        model: 5

        Rectangle {
            required property int index
            readonly property string tint: root.colors[index] ?? ""

            width: 14
            height: 14
            radius: 7
            visible: tint !== ""
            color: tint !== "" ? tint : "transparent"
            border.width: 1
            border.color: Qt.alpha(Tokens.text, 0.28)

            Behavior on color {
                ColorAnimation {
                    duration: Tokens.moveMs
                }
            }
        }
    }
}
