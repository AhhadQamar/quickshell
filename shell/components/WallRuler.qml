// The panel's ruler, with something to say: one tick for every wallpaper in the row. The ticks up to
// the one you are on are lit (the way the other panels show how far the search narrowed), the ones
// around it rise like the shell's other rulers, and the wallpaper in use stands taller in green.
// Ticks swing up left to right when the panel opens. Press or drag on it to move through the row.
// With more wallpapers than room, a tick stands for several of them.
import QtQuick
import qs.core

Item {
    id: root

    // How many wallpapers there are, and which one is in use (-1 if it is not in the row)
    property int total: 0
    property int inUse: -1
    property int cursor: 0
    // The surface's reveal, 0..1
    property real reveal: 1
    // At most one tick every four pixels
    readonly property int ticks: Math.max(0, Math.min(total, Math.floor(width / 4)))
    readonly property real pitch: ticks > 0 ? width / ticks : 0
    // Where the cursor falls among the ticks, as a fraction of one
    readonly property real at: total > 0 ? (cursor + 0.5) * ticks / total : 0

    signal picked(int index)

    implicitHeight: 26

    function indexAt(x: real): int {
        return Math.max(0, Math.min(total - 1, Math.floor(x / Math.max(1, width) * total)));
    }

    Repeater {
        model: root.ticks

        Rectangle {
            id: tick

            required property int index
            // How close it is to the cursor, in ticks, and the rise that follows
            readonly property real lift: Math.pow(Math.max(0, 1 - Math.abs(index + 0.5 - root.at) / 5), 2)
            // The ticks swing in from the left as the panel opens (a little overshoot, then settle)
            readonly property real arrive: Math.max(0, Math.min(1, root.reveal * 1.7 - 0.7 * index / Math.max(1, root.ticks)))

            x: index * root.pitch + (root.pitch - width) / 2
            width: Math.max(1.5, Math.min(3, root.pitch - 2))
            height: (7 + 15 * lift + (mine ? 6 : 0)) * arrive * (1 + 0.35 * Math.sin(Math.PI * arrive))
            anchors.bottom: parent.bottom
            anchors.bottomMargin: 3
            radius: width / 2
            // The one in use: its tick stands for it (the first of its group is enough)
            readonly property bool mine: root.inUse >= 0 && Math.floor(root.inUse * root.ticks / root.total) === index
            color: mine ? Tokens.ok : (index + 0.5 <= root.at ? Tokens.accent : Tokens.dim)
            opacity: mine ? 1 : 0.4 + 0.6 * lift

            Behavior on height {
                NumberAnimation {
                    duration: Tokens.fadeMs
                    easing.type: Tokens.easeMove
                }
            }
        }
    }

    MouseArea {
        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        onWheel: wheel => root.picked(Math.max(0, Math.min(root.total - 1, root.cursor + ((wheel.angleDelta.y !== 0 ? wheel.angleDelta.y : wheel.angleDelta.x) < 0 ? 1 : -1))))
        onPressed: mouse => root.picked(root.indexAt(mouse.x))
        onPositionChanged: mouse => {
            if (pressed)
                root.picked(root.indexAt(mouse.x));
        }
    }
}
