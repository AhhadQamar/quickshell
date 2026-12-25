// A hairline with a short light running along it, for work whose length is unknown.
import QtQuick
import qs.core

Rectangle {
    id: root

    property bool running: false

    implicitHeight: 2
    radius: 1
    color: Tokens.trackThin
    clip: true

    Rectangle {
        id: light

        width: parent.width * 0.3
        height: parent.height
        radius: 1
        color: Tokens.accent
        visible: root.running
        // With motion reduced it rests in the middle
        x: (parent.width - width) / 2

        NumberAnimation on x {
            running: root.running && root.visible && !Tokens.reduceMotion
            from: -light.width
            to: root.width
            duration: Tokens.ms(1100)
            loops: Animation.Infinite
            easing.type: Easing.InOutSine
        }
    }
}
