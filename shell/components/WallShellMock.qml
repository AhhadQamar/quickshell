// A miniature of the shell drawn over the front card in the colours this wallpaper would give it:
// the bar hanging from the top edge with its ruler and workspace dots, and a panel open beneath it.
// So the card shows the wallpaper and what the shell will look like on it. It is only a drawing;
// the real colours come from matugen when the wallpaper is chosen.
import QtQuick
import qs.core

Item {
    id: root

    // The wallpaper's main colours, strongest first
    property var palette: []
    // 0..1, how much of it shows
    property real shown: 1

    readonly property color accent: palette.length > 0 ? palette[0] : Tokens.accent
    readonly property color base: palette.length > 0 ? Qt.darker(palette[palette.length - 1], 3.2) : Matugen.background
    readonly property color ink: Qt.tint(base, Qt.alpha(Tokens.text, 0.85))

    opacity: shown

    // The bar
    Rectangle {
        id: bar

        anchors.horizontalCenter: parent.horizontalCenter
        y: -radius - (1 - root.shown) * 8
        width: Math.round(root.width * 0.56)
        height: 22 + radius
        radius: 9
        color: Qt.alpha(root.base, 0.9)

        Row {
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.bottom: parent.bottom
            anchors.bottomMargin: 6
            spacing: 5

            Repeater {
                model: 3

                Rectangle {
                    required property int index

                    anchors.verticalCenter: parent.verticalCenter
                    width: index === 0 ? 14 : 5
                    height: 5
                    radius: 2.5
                    color: index === 0 ? root.accent : Qt.alpha(root.ink, 0.35)
                }
            }
        }
        // The ruler on the bar: ticks, the middle ones taller
        Row {
            anchors.left: parent.left
            anchors.leftMargin: 10
            anchors.bottom: parent.bottom
            anchors.bottomMargin: 6
            spacing: 3

            Repeater {
                model: 7

                Rectangle {
                    required property int index

                    anchors.bottom: parent.bottom
                    width: 1
                    height: index === 3 ? 9 : 5
                    color: index === 3 ? root.accent : Qt.alpha(root.ink, 0.4)
                }
            }
        }
    }

    // A panel open under the bar
    Rectangle {
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.top: bar.bottom
        anchors.topMargin: 4
        width: Math.round(root.width * 0.4)
        height: Math.round(root.height * 0.36)
        radius: 8
        color: Qt.alpha(root.base, 0.86)
        opacity: root.shown

        Column {
            anchors.fill: parent
            anchors.margins: 9
            spacing: 6

            Rectangle {
                width: parent.width * 0.5
                height: 4
                radius: 2
                color: root.accent
            }
            Repeater {
                model: 3

                Rectangle {
                    required property int index

                    width: parent.width * (0.95 - index * 0.18)
                    height: 3
                    radius: 1.5
                    color: Qt.alpha(root.ink, 0.28)
                }
            }
        }
    }
}
