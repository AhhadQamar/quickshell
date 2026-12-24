// Brightness, drawn: a sun whose eight rays grow with the level. `level` is 0..1.
// On the 16-unit grid the disc is centred on (8, 8) and the rays start 5.5 units out.
import QtQuick
import qs.core

Glyph {
    id: root

    property real level: 0

    // How long each ray is, in grid units
    property real ray: 0.3 + 1.5 * Math.max(0, Math.min(1, level))

    Behavior on ray {
        NumberAnimation {
            duration: Tokens.moveMs
            easing.type: Tokens.easeMove
        }
    }

    Rectangle {
        anchors.centerIn: parent
        width: 7 * root.u
        height: width
        radius: width / 2
        antialiasing: true
        color: "transparent"
        border.color: root.color
        border.width: root.sw
    }

    Repeater {
        model: 8

        // A spoke from the centre, turned into place; only its outer end is painted
        Item {
            required property int index

            x: 8 * root.u
            y: 8 * root.u
            rotation: index * 45

            Rectangle {
                x: 5.5 * root.u
                y: -height / 2
                width: root.ray * root.u + height / 2
                height: root.sw
                radius: height / 2
                antialiasing: true
                color: root.color
            }
        }
    }
}
