// A grid with one selection: the grid twin of SelectList. One frame glides from cell to
// cell, and the pointer moves the selection only when it really moves over a cell.
// Cells are PanelTile items.
import QtQuick
import qs.core

GridView {
    id: root

    // The selected cell (the owner moves it with the keys)
    property int cursor: 0
    // The surface's reveal, 0..1: cells enter one after another while the panel opens
    property real reveal: 1
    // Shown in the middle when there are no cells
    property string empty: ""

    signal hoverIndex(int index)

    currentIndex: cursor
    clip: true
    boundsBehavior: Flickable.StopAtBounds
    highlightFollowsCurrentItem: true
    highlightMoveDuration: Tokens.moveMs

    // The frame that glides from cell to cell
    highlight: Item {
        Rectangle {
            anchors.fill: parent
            anchors.margins: 3
            radius: Tokens.rowR + 2
            color: "transparent"
            border.width: 2
            border.color: Tokens.accent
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
