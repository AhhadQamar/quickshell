// The base of a row in a SelectList. It takes the list's width and row height,
// fades and slides in with the panel (one row after another), follows the pointer
// and reports clicks. Put the row's content inside it.
import QtQuick
import qs.core

Item {
    id: root

    required property int index
    default property alias content: holder.data
    readonly property bool current: ListView.view ? ListView.view.currentIndex === index : false
    // 0..1: this row's own entrance, a little later for each row (the first eight)
    readonly property real appear: {
        const r = ListView.view ? ListView.view.reveal : 1;
        return Math.max(0, Math.min(1, (r - 0.22 - Math.min(index, 8) * 0.045) / 0.3));
    }

    // Driven by the list's add and remove transitions
    property real fade: 1

    signal clicked

    width: ListView.view ? ListView.view.width : implicitWidth
    height: ListView.view ? ListView.view.rowHeight : implicitHeight
    opacity: appear * fade
    transform: Translate {
        y: (1 - root.appear) * 8
    }

    MouseArea {
        z: -1
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onPositionChanged: mouse => {
            const view = root.ListView.view;
            if (!view)
                return;
            // Keys scrolling the list slide rows under a resting pointer: that is not a move
            const p = mapToItem(null, mouse.x, mouse.y);
            if (view.pointerMoved(p.x, p.y))
                view.hoverIndex(root.index);
        }
        onClicked: root.clicked()
    }

    Item {
        id: holder

        anchors.fill: parent
    }
}
