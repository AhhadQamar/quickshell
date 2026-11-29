// A strip of fine ticks. The active span is lit; the marker is the accent needle.
import QtQuick
import qs.core

Item {
    id: root

    property real from: 0
    property real to: 0
    property real marker: -1
    readonly property int count: Math.max(0, Math.floor(width / 6))

    implicitHeight: 10

    Repeater {
        model: root.count

        Rectangle {
            required property int index
            readonly property real frac: (index + 0.5) / root.count

            x: index * 6
            width: 1.5
            height: 3 + 3 * Math.abs(Math.sin(index * 1.7))
            anchors.bottom: parent.bottom
            color: frac >= root.from && frac <= root.to ? Tokens.rulerOn : Tokens.rulerOff
        }
    }

    Rectangle {
        visible: root.marker >= 0
        x: root.marker * root.width - 1
        width: 2
        height: 7
        anchors.bottom: parent.bottom
        color: Tokens.accent
    }
}
