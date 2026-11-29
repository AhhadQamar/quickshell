// Progress. Segmented (a line every 8px) for the selected item, thin for the rest.
import QtQuick
import qs.core

Item {
    id: root

    property real value: 0
    property bool segmented: false
    property color tint: Tokens.accent
    readonly property int cells: Math.max(1, Math.floor(width / 8))

    implicitHeight: segmented ? 10 : 2

    Rectangle {
        visible: !root.segmented
        anchors.fill: parent
        radius: 1
        color: Tokens.trackThin

        Rectangle {
            width: parent.width * Math.max(0, Math.min(1, root.value))
            height: parent.height
            radius: 1
            color: root.tint
        }
    }

    Repeater {
        model: root.segmented ? root.cells : 0

        Rectangle {
            required property int index

            x: index * 8
            width: 2
            height: root.height
            color: (index + 0.5) / root.cells <= root.value ? root.tint : Tokens.trackLine
        }
    }
}
