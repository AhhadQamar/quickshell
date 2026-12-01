// The wallpaper switcher: a grid of thumbnails. Choosing one makes it the wallpaper and
// the shell's colours follow it. Type to filter by file name.
//
// Shortcuts are not printed here; the "?" chip shows them (see ShortcutSheet).
import QtQuick
import QtQuick.Layouts
import qs.core
import qs.components
import qs.services
import qs.host

Surface {
    id: root

    readonly property int columns: 3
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
    preferredHeight: Tokens.stageH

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
        anchors.leftMargin: 24
        anchors.rightMargin: 24
        anchors.topMargin: 20
        anchors.bottomMargin: 16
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

        ShortcutSheet {
            visible: root.showHelp
            Layout.topMargin: Tokens.spaceXl
            shortcuts: root.shortcuts
        }

        Label {
            visible: !root.showHelp && root.shown.length === 0
            Layout.alignment: Qt.AlignHCenter
            Layout.topMargin: 110
            text: Wallpapers.scanned ? "No wallpapers in " + Config.wallpaperDir.replace(Config.home, "~") : "Looking…"
            color: Tokens.dim
        }

        GridView {
            id: grid

            visible: !root.showHelp && root.shown.length > 0
            Layout.fillWidth: true
            Layout.fillHeight: true
            Layout.topMargin: Tokens.spaceLg
            clip: true
            boundsBehavior: Flickable.StopAtBounds
            cellWidth: Math.floor(width / root.columns)
            cellHeight: Math.round(cellWidth * 0.64)
            model: root.shown

            delegate: Item {
                id: cell

                required property int index
                required property var modelData
                readonly property bool current: modelData.path === Wallpapers.currentPath
                readonly property bool picked: root.cursor === index

                width: grid.cellWidth
                height: grid.cellHeight

                Rectangle {
                    anchors.fill: parent
                    anchors.margins: 4
                    radius: Tokens.rowR
                    color: Tokens.fill
                    border.width: cell.picked || cell.current ? 2 : 1
                    border.color: cell.picked ? Tokens.accent : (cell.current ? Tokens.ok : Tokens.outline)

                    Image {
                        anchors.fill: parent
                        anchors.margins: 3
                        source: "file://" + cell.modelData.thumb
                        asynchronous: true
                        fillMode: Image.PreserveAspectCrop
                        sourceSize.width: 320
                        sourceSize.height: 200
                    }

                    // The one in use
                    Icon {
                        visible: cell.current
                        anchors.right: parent.right
                        anchors.top: parent.top
                        anchors.margins: 8
                        text: Icons.check
                        tint: Tokens.ok
                    }
                }

                MouseArea {
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onEntered: root.cursor = cell.index
                    onClicked: Wallpapers.apply(cell.modelData)
                }
            }
        }
    }
}
