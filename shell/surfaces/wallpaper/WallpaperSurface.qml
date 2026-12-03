// The wallpaper switcher: a grid of thumbnails. Choosing one makes it the wallpaper and
// the shell's colours follow it. Type to filter by file name. A single frame glides
// from thumbnail to thumbnail; the wallpaper in use wears a check.
//
// Opens like the other panels: a PanelHeader (title, how many, and the search field
// with the "?" chip), then the grid. Shortcuts are not printed here; the "?" chip
// shows them (see ShortcutSheet).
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
    preferredHeight: Tokens.panelPad * 2 + Tokens.headerH + Tokens.spaceLg + 3 * cellH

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

        PanelHeader {
            title: "Wallpaper"
            status: root.shown.length === Wallpapers.list.length ? String(Wallpapers.list.length) : root.shown.length + " of " + Wallpapers.list.length
            helpOn: root.showHelp
            onHelpToggled: root.showHelp = !root.showHelp

            SearchPill {
                id: search

                width: 200
                placeholder: "Search"
                onKeyPressed: event => {
                    const intent = Nav.read(event, true);
                    if (intent === "left" || intent === "prev")
                        root.move(-1, 0);
                    else if (intent === "right" || intent === "next")
                        root.move(1, 0);
                    else if (intent === "up")
                        root.move(0, -1);
                    else if (intent === "down")
                        root.move(0, 1);
                    else if (intent === "accept")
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
        }

        // The grid and the shortcut sheet lie on top of each other and cross-fade, so the
        // panel never changes size when the sheet opens
        Item {
            Layout.fillWidth: true
            Layout.fillHeight: true
            Layout.topMargin: Tokens.spaceLg

            SelectGrid {
                id: grid

                anchors.fill: parent
                opacity: root.showHelp ? 0 : 1
                visible: opacity > 0.01
                cellWidth: root.cellW
                cellHeight: root.cellH
                model: root.shown
                cursor: root.cursor
                reveal: root.reveal
                empty: Wallpapers.scanned ? "No wallpapers in " + Config.wallpaperDir.replace(Config.home, "~") : "Looking…"
                onHoverIndex: index => root.cursor = index

                Behavior on opacity {
                    NumberAnimation {
                        duration: Tokens.fadeMs
                    }
                }

                delegate: PanelTile {
                    id: tile

                    required property var modelData
                    readonly property bool inUse: modelData.path === Wallpapers.currentPath

                    onClicked: Wallpapers.apply(modelData)

                    ClippingRectangle {
                        anchors.fill: parent
                        anchors.margins: 5
                        radius: Tokens.rowR
                        color: Tokens.fill

                        Image {
                            anchors.fill: parent
                            source: "file://" + tile.modelData.thumb
                            asynchronous: true
                            fillMode: Image.PreserveAspectCrop
                            sourceSize.width: 320
                            sourceSize.height: 200
                        }

                        // The one in use
                        Rectangle {
                            visible: tile.inUse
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
