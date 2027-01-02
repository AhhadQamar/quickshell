// The wallpapers as a grid of thumbnails, for finding one among many. A click picks a tile,
// a click on the picked one (or Enter) applies it. The owner keeps `cursor`.
import QtQuick
import Quickshell.Widgets
import qs.core

GridView {
    id: root

    property var entries: []
    property int cursor: 0
    property string currentPath: ""
    // Paths marked with the heart
    property var favourites: []
    // A path as a title, given by the owner
    property var titleOf: path => ""
    readonly property int columns: 4

    signal picked(int index)
    signal applied(int index)

    model: entries
    currentIndex: cursor
    // Never zero: before the grid has a size, empty cells would be made without end
    cellWidth: Math.max(80, Math.floor(width / columns))
    // Whole rows only: the height is shared by as many as come closest to a screen's shape
    readonly property int visibleRows: Math.max(1, Math.round(height / (cellWidth * 0.625)))
    cellHeight: Math.max(50, Math.floor(height / visibleRows))
    snapMode: GridView.SnapToRow
    clip: true
    boundsBehavior: Flickable.StopAtBounds
    highlightMoveDuration: Tokens.moveMs
    onCursorChanged: positionViewAtIndex(cursor, GridView.Contain)
    onVisibleChanged: if (visible)
        positionViewAtIndex(cursor, GridView.Center)

    delegate: Item {
        id: cell

        required property int index
        required property var modelData
        readonly property bool current: index === root.cursor
        readonly property bool inUse: modelData.path === root.currentPath

        width: root.cellWidth
        height: root.cellHeight

        ClippingRectangle {
            anchors.fill: parent
            anchors.margins: Tokens.spaceSm
            radius: Tokens.rowR
            color: Tokens.fill
            border.width: cell.current ? 2 : 1
            border.color: cell.current ? Tokens.accent : Tokens.outline
            scale: cell.current || hover.hovered ? 1 : 0.96
            opacity: cell.current || hover.hovered ? 1 : 0.75

            Behavior on scale {
                NumberAnimation {
                    duration: Tokens.moveMs
                    easing.type: Tokens.easeMove
                }
            }
            Behavior on opacity {
                NumberAnimation {
                    duration: Tokens.fadeMs
                }
            }

            Image {
                anchors.fill: parent
                source: "file://" + cell.modelData.thumb
                asynchronous: true
                fillMode: Image.PreserveAspectCrop
                sourceSize.width: 320
                sourceSize.height: 200
            }
            // Its name, on the picked or hovered tile
            Rectangle {
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.bottom: parent.bottom
                height: Math.round(parent.height * 0.45)
                opacity: cell.current || hover.hovered ? 1 : 0

                gradient: Gradient {
                    GradientStop {
                        position: 0
                        color: "transparent"
                    }
                    GradientStop {
                        position: 1
                        color: Qt.alpha(Matugen.background, 0.9)
                    }
                }

                Behavior on opacity {
                    NumberAnimation {
                        duration: Tokens.fadeMs
                    }
                }

                Label {
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.bottom: parent.bottom
                    anchors.margins: Tokens.spaceMd
                    text: root.titleOf(cell.modelData.path)
                    elide: Text.ElideRight
                    font.pixelSize: Tokens.fsMeta
                    font.weight: Font.DemiBold
                }
            }
            WallHeart {
                visible: root.favourites.indexOf(cell.modelData.path) >= 0
                anchors.left: parent.left
                anchors.top: parent.top
                anchors.margins: Tokens.spaceMd
            }
            // The one in use
            Rectangle {
                visible: cell.inUse
                anchors.right: parent.right
                anchors.top: parent.top
                anchors.margins: Tokens.spaceMd
                width: 20
                height: 20
                radius: width / 2
                color: Qt.alpha(Matugen.background, 0.85)
                border.width: 1
                border.color: Tokens.ok

                CheckGlyph {
                    anchors.centerIn: parent
                    width: 12
                    height: 12
                    color: Tokens.ok
                }
            }
        }
        HoverHandler {
            id: hover

            cursorShape: Qt.PointingHandCursor
        }
        TapHandler {
            onTapped: cell.current ? root.applied(cell.index) : root.picked(cell.index)
        }
    }
}
