// The wallpaper switcher: a grid of thumbnails. Choosing one makes it the wallpaper and
// the shell's colours follow it. Type to filter by file name. A single frame glides
// from thumbnail to thumbnail; the wallpaper in use wears a check.
//
// Shortcuts are not printed here; the "?" chip shows them (see ShortcutSheet).
import QtQuick
import QtQuick.Layouts
import Quickshell.Widgets
import qs.core
import qs.components
import qs.services
import qs.host

Surface {
    id: root

    readonly property int columns: 3
    readonly property int cellW: Math.floor((preferredWidth - 2 * Tokens.panelPad) / columns)
    readonly property int cellH: Math.round(cellW * 0.64)
    readonly property var shown: {
        const q = search.text.toLowerCase().trim();
        return Wallpapers.list.filter(w => q === "" || w.path.toLowerCase().indexOf(q) >= 0);
    }
    property bool showHelp: false
    property int cursor: 0

    readonly property var shortcuts: [
        {
            "k": ["←", "→", "↑", "↓"],
            "d": "Move (the arrows keep the search)"
        },
        {
            "k": ["↵"],
            "d": "Use this wallpaper"
        },
        {
            "k": ["Esc"],
            "d": "Clear the search, then close"
        }
    ]

    focusItem: search.field
    title: "Wallpaper"
    modal: true
    preferredWidth: Tokens.stageW
    // Three rows of thumbnails, always, so the panel keeps its size while you filter
    preferredHeight: Tokens.panelPad * 2 + Tokens.searchH + Tokens.spaceLg + 3 * cellH

    function move(dx: int, dy: int): void {
        const n = shown.length;
        if (n === 0)
            return;
        const next = cursor + dx + dy * columns;
        if (next >= 0 && next < n)
            cursor = next;
        grid.positionViewAtIndex(cursor, GridView.Contain);
    }

    onShownChanged: cursor = 0

    Component.onCompleted: Wallpapers.rescan()

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: Tokens.panelPad
        spacing: 0

        RowLayout {
            Layout.fillWidth: true
            spacing: Tokens.spaceLg

            SearchPill {
                id: search

                Layout.fillWidth: true
                placeholder: "Search wallpapers"
                onKeyPressed: event => {
                    if (event.key === Qt.Key_Left)
                        root.move(-1, 0);
                    else if (event.key === Qt.Key_Right || event.key === Qt.Key_Tab)
                        root.move(1, 0);
                    else if (event.key === Qt.Key_Up)
                        root.move(0, -1);
                    else if (event.key === Qt.Key_Down)
                        root.move(0, 1);
                    else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter)
                        Wallpapers.apply(root.shown[root.cursor]);
                    else if (event.key === Qt.Key_Escape) {
                        if (search.text !== "")
                            search.text = "";
                        else
                            root.closeRequested();
                    } else
                        return;
                    event.accepted = true;
                }
            }
            Chip {
                size: 26
                text: "?"
                active: root.showHelp
                onClicked: root.showHelp = !root.showHelp
            }
        }

        Item {
            Layout.fillWidth: true
            Layout.fillHeight: true
            Layout.topMargin: Tokens.spaceLg

            Label {
                anchors.centerIn: parent
                visible: !root.showHelp && root.shown.length === 0
                text: Wallpapers.scanned ? "No wallpapers in " + Config.wallpaperDir.replace(Config.home, "~") : "Looking…"
                color: Tokens.dim
            }

            GridView {
                id: grid

                anchors.fill: parent
                opacity: root.showHelp ? 0 : 1
                visible: opacity > 0.01 && root.shown.length > 0
                clip: true
                boundsBehavior: Flickable.StopAtBounds
                cellWidth: root.cellW
                cellHeight: root.cellH
                model: root.shown
                currentIndex: root.cursor
                highlightFollowsCurrentItem: true
                highlightMoveDuration: Tokens.moveMs

                Behavior on opacity {
                    NumberAnimation {
                        duration: Tokens.fadeMs
                    }
                }

                // The frame that glides from thumbnail to thumbnail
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

                delegate: Item {
                    id: cell

                    required property int index
                    required property var modelData
                    readonly property bool inUse: modelData.path === Wallpapers.currentPath
                    // This thumbnail's own entrance, a little later for each one
                    readonly property real appear: Math.max(0, Math.min(1, (root.reveal - 0.2 - Math.min(index, 11) * 0.03) / 0.3))

                    width: grid.cellWidth
                    height: grid.cellHeight
                    opacity: appear
                    scale: 0.95 + 0.05 * appear

                    ClippingRectangle {
                        anchors.fill: parent
                        anchors.margins: 5
                        radius: Tokens.rowR
                        color: Tokens.fill

                        Image {
                            anchors.fill: parent
                            source: "file://" + cell.modelData.thumb
                            asynchronous: true
                            fillMode: Image.PreserveAspectCrop
                            sourceSize.width: 320
                            sourceSize.height: 200
                        }

                        // The one in use
                        Rectangle {
                            visible: cell.inUse
                            anchors.right: parent.right
                            anchors.top: parent.top
                            anchors.margins: Tokens.spaceMd
                            width: 20
                            height: 20
                            radius: 10
                            color: Tokens.surface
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

                    MouseArea {
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onPositionChanged: root.cursor = cell.index
                        onClicked: Wallpapers.apply(cell.modelData)
                    }
                }
            }

            ShortcutSheet {
                anchors.left: parent.left
                anchors.top: parent.top
                anchors.topMargin: Tokens.spaceMd
                opacity: root.showHelp ? 1 : 0
                visible: opacity > 0.01
                shortcuts: root.shortcuts

                Behavior on opacity {
                    NumberAnimation {
                        duration: Tokens.fadeMs
                    }
                }
            }
        }
    }
}
