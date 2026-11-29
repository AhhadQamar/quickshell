// A history of samples as ticks; the accent needle marks now.
import QtQuick
import qs.core

Item {
    id: root

    property var samples: []
    property int nowIndex: -1

    implicitHeight: 18

    Repeater {
        model: root.samples.length

        Rectangle {
            required property int index

            x: index * 8
            width: 2
            height: root.samples[index]
            radius: 1
            anchors.bottom: parent.bottom
            color: index <= root.nowIndex ? Tokens.accent : Tokens.trackLine
        }
    }

    Rectangle {
        visible: root.nowIndex >= 0
        x: root.nowIndex * 8
        width: 2
        height: root.height
        radius: 1
        anchors.bottom: parent.bottom
        color: Tokens.accent
    }
}
