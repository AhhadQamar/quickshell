// The base of a cell in a SelectGrid: the grid twin of PanelRow. It takes the grid's cell
// size, fades and grows in with the panel (a little later for each cell), follows the
// pointer and reports clicks. Put the cell's content inside it.
import QtQuick
import qs.core

Item {
    id: root

    required property int index
    default property alias content: holder.data
    readonly property bool current: GridView.view ? GridView.view.currentIndex === index : false
    // 0..1: this cell's own entrance (the first twelve are staggered)
    readonly property real appear: {
        const r = GridView.view ? GridView.view.reveal : 1;
        return Math.max(0, Math.min(1, (r - 0.2 - Math.min(index, 11) * 0.03) / 0.3));
    }

    signal clicked

    width: GridView.view ? GridView.view.cellWidth : implicitWidth
    height: GridView.view ? GridView.view.cellHeight : implicitHeight
    opacity: appear
    scale: 0.95 + 0.05 * appear

    MouseArea {
        z: -1
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onPositionChanged: {
            if (root.GridView.view)
                root.GridView.view.hoverIndex(root.index);
        }
        onClicked: root.clicked()
    }

    Item {
        id: holder

        anchors.fill: parent
    }
}
