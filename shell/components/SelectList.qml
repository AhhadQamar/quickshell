// A list with one selection. The selection is a single highlight that glides from
// row to row (and the list scrolls with it), instead of each row switching its own
// outline on and off. Rows are PanelRow items.
//
// The owner moves `cursor` with the keys. The pointer moves it only when it really
// moves over a row (hoverIndex), so a list that changes under a resting pointer
// cannot steal the selection while you type.
import QtQuick
import qs.core

GlideList {
    id: root

    property int cursor: 0
    // The surface's reveal, 0..1: rows enter one after another while the panel opens
    property real reveal: 1
    property int rowHeight: Tokens.rowH
    // The highlight's colours: the owner can tint it (a dangerous action reads red)
    property color glideFill: Tokens.rowFill
    property color glideBorder: Tokens.accent
    // Shown in the middle when there are no rows
    property string empty: ""

    signal hoverIndex(int index)

    // Where the pointer was at its last real move (the window's pixels). A row under a resting
    // pointer also gets "position changed" when the list scrolls beneath it; this tells the two apart.
    property real lastPointerX: -1
    property real lastPointerY: -1

    function pointerMoved(x: real, y: real): bool {
        if (Math.abs(x - lastPointerX) < 0.5 && Math.abs(y - lastPointerY) < 0.5)
            return false;
        lastPointerX = x;
        lastPointerY = y;
        return true;
    }

    currentIndex: cursor
    clip: true
    spacing: 2
    boundsBehavior: Flickable.StopAtBounds
    highlightFollowsCurrentItem: true
    highlightMoveDuration: Tokens.moveMs
    highlightResizeDuration: 0
    highlightRangeMode: ListView.ApplyRange
    preferredHighlightBegin: 0
    preferredHighlightEnd: height

    highlight: Rectangle {
        radius: Tokens.rowR
        color: root.glideFill
        border.width: 1
        border.color: root.glideBorder

        Behavior on color {
            ColorAnimation {
                duration: Tokens.fadeMs
            }
        }
        Behavior on border.color {
            ColorAnimation {
                duration: Tokens.fadeMs
            }
        }
    }

    // Placed by hand, not with anchors.centerIn: a child of a view lives in its scrolling
    // content, which has no height while there is nothing in it, so "parent" is not the view.
    Label {
        x: (root.width - width) / 2
        y: (root.height - height) / 2
        visible: root.count === 0 && root.empty !== ""
        text: root.empty
        color: Tokens.dim
    }
}
