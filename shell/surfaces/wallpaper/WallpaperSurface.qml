// The wallpaper switcher: a deck of cards, the highlighted wallpaper large in front and its neighbours
// behind it. Choosing one makes it the wallpaper and the shell's colours follow it. Type to filter by
// file name. The ruler on top has a tick for every wallpaper: lit up to the one you are on, and the one
// in use standing taller in green; drag on it to move through the row. The whole panel is tinted by
// the wallpaper you are on (blurred behind it),
// and under the deck is a card (WallInfo): its name, where it is in the row, its resolution,
// size and main colours, the favourite heart and the button that uses it. The header switches
// the live preview; the row below it filters to the favourites, picks the view and searches. The deck can give way to a grid (Ctrl+G) for finding one among many.
//
// Opens like the other panels: a PanelHeader (title, how many, and the search field with the "?" chip).
// Shortcuts are not printed here; the "?" chip shows them (see ShortcutSheet).
import QtQuick
import QtQuick.Layouts
import qs.core
import qs.components
import qs.services
import qs.host

Surface {
    id: root

    readonly property int contentW: preferredWidth - 2 * Tokens.panelPad
    readonly property var shown: {
        const q = search.text.toLowerCase().trim();
        // (the favourites are only read, and so only watched, while that filter is on)
        return Wallpapers.list.filter(w => (!favOnly || Wallpapers.isFavourite(w.path)) && (q === "" || w.path.toLowerCase().indexOf(q) >= 0));
    }
    readonly property var selected: shown[cursor] ?? null
    property bool showHelp: false
    property bool favOnly: false
    // A short message in the header ("" = the count)
    property string said: ""
    property int cursor: 0

    readonly property var shortcuts: [
        {
            "k": ["←", "→"],
            "d": "Previous, next (the arrows keep the search)"
        },
        {
            "k": ["↑", "↓"],
            "d": "Jump a row in the grid, six in the deck"
        },
        {
            "k": ["↵"],
            "d": "Use this wallpaper"
        },
        {
            "k": ["Ctrl", "G"],
            "d": "Grid or deck"
        },
        {
            "k": ["Ctrl", "P"],
            "d": "Live preview on or off"
        },
        {
            "k": ["Ctrl", "R"],
            "d": "A random wallpaper"
        },
        {
            "k": ["Ctrl", "L"],
            "d": "Favourite (+Shift: show only favourites)"
        },
        {
            "k": ["Home", "End"],
            "d": "First, last (empty search)"
        },
        {
            "k": ["?"],
            "d": "Show or hide these keys (empty search)"
        },
        {
            "k": ["Esc"],
            "d": "Clear the search, then close (puts the old one back)"
        }
    ]

    focusItem: search.field
    title: "Wallpaper"
    modal: true
    preferredWidth: 900
    // The deck and the name: fixed, so the panel keeps its size while you filter
    preferredHeight: Tokens.panelPad * 2 + ruler.implicitHeight + Tokens.spaceMd + Tokens.headerH + Tokens.spaceMd + toolbar.implicitHeight + Tokens.spaceLg + stageH + Tokens.spaceLg + card.implicitHeight

    function move(step: int): void {
        const n = shown.length;
        if (n > 0)
            cursor = Math.max(0, Math.min(n - 1, cursor + step));
    }

    // Opens on the wallpaper in use, or on the first one when searching
    function home(): int {
        if (search.text.trim() !== "")
            return 0;
        const at = shown.findIndex(w => w.path === Wallpapers.currentPath);
        return at >= 0 ? at : 0;
    }

    function choose(index: int): void {
        const w = shown[index];
        if (w)
            Wallpapers.apply(w);
    }

    // Any but the one in use
    function random(): void {
        const others = shown.map((w, i) => i).filter(i => shown[i].path !== Wallpapers.currentPath);
        if (others.length > 0) {
            cursor = others[Math.floor(Math.random() * others.length)];
            choose(cursor);
        }
    }

    // Under the favourites filter, unmarking one leaves the cursor where it was
    function toggleFavourite(): void {
        if (!selected)
            return;
        const at = cursor;
        Wallpapers.toggleFavourite(selected.path);
        if (favOnly)
            cursor = Math.max(0, Math.min(shown.length - 1, at));
    }

    function togglePreview(): void {
        Wallpapers.livePreview = !Wallpapers.livePreview;
        if (Wallpapers.livePreview)
            rest.restart();
        else
            Wallpapers.cancelPreview();
    }

    // The grid is only as tall as its rows, three at most. The shortcut sheet needs the deck's room
    readonly property int gridRows: Math.max(1, Math.min(3, Math.ceil(shown.length / 4)))
    readonly property int stageH: Wallpapers.gridView && !showHelp ? Math.round(deck.implicitHeight * gridRows / 3) : deck.implicitHeight

    // Only after resting a moment, so moving through the row does not flicker
    onSelectedChanged: rest.restart()

    Timer {
        id: saidTimer

        interval: 1800
        onTriggered: root.said = ""
    }

    Timer {
        id: rest

        interval: 700
        onTriggered: Wallpapers.preview(root.selected)
    }

    onShownChanged: cursor = home()

    Component.onCompleted: Wallpapers.rescan()

    // The wallpaper you are on, blurred, behind everything
    WallBackdrop {
        anchors.fill: parent
        source: root.selected ? root.selected.thumb : ""
    }

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: Tokens.panelPad
        spacing: 0

        // The panel's ruler: a tick for every wallpaper, lit up to the one you are on
        WallRuler {
            id: ruler

            Layout.fillWidth: true
            Layout.bottomMargin: Tokens.spaceMd
            total: root.shown.length
            inUse: root.shown.findIndex(w => w.path === Wallpapers.currentPath)
            cursor: root.cursor
            reveal: root.reveal
            opacity: root.showHelp ? 0.25 : 1
            onPicked: index => root.cursor = index
        }

        PanelHeader {
            title: "Wallpaper"
            status: root.said !== "" ? root.said : (root.shown.length === Wallpapers.list.length ? String(Wallpapers.list.length) : root.shown.length + " of " + Wallpapers.list.length)
            helpOn: root.showHelp
            onHelpToggled: root.showHelp = !root.showHelp

            Row {
                anchors.verticalCenter: parent.verticalCenter
                spacing: Tokens.spaceSm

                Caption {
                    anchors.verticalCenter: parent.verticalCenter
                    text: "Preview"
                }
                Toggle {
                    anchors.verticalCenter: parent.verticalCenter
                    on: Wallpapers.livePreview
                    onClicked: root.togglePreview()
                }
            }
        }

        // What is shown and how: the filter, the view, a random pick and the search
        RowLayout {
            id: toolbar

            Layout.fillWidth: true
            Layout.topMargin: Tokens.spaceMd
            spacing: Tokens.spaceMd

            GlassTabs {
                labels: ["All", "Favourites"]
                selected: root.favOnly ? 1 : 0
                onPicked: i => root.favOnly = i === 1
            }
            Rectangle {
                Layout.preferredWidth: 1
                Layout.preferredHeight: 16
                color: Tokens.outline
            }
            GlassTabs {
                labels: ["Deck", "Grid"]
                selected: Wallpapers.gridView ? 1 : 0
                onPicked: i => Wallpapers.gridView = i === 1
            }
            Pill {
                text: "Random"
                onClicked: root.random()
            }
            SearchPill {
                id: search

                Layout.fillWidth: true
                placeholder: "Search"
                onKeyPressed: event => {
                    const intent = Nav.read(event, true);
                    const ctrl = event.modifiers & Qt.ControlModifier;
                    const row = Wallpapers.gridView ? 4 : 6;
                    // "?" is text once you have typed something, as in the launcher
                    if (event.text === "?" && (search.text === "" || root.showHelp))
                        root.showHelp = !root.showHelp;
                    else if (root.showHelp && event.key === Qt.Key_Escape)
                        root.showHelp = false;
                    else if (ctrl && event.key === Qt.Key_G)
                        Wallpapers.gridView = !Wallpapers.gridView;
                    else if (ctrl && event.key === Qt.Key_P)
                        root.togglePreview();
                    else if (ctrl && event.key === Qt.Key_L && (event.modifiers & Qt.ShiftModifier))
                        root.favOnly = !root.favOnly;
                    else if (ctrl && event.key === Qt.Key_L)
                        root.toggleFavourite();
                    else if (ctrl && event.key === Qt.Key_R)
                        root.random();
                    else if (search.text === "" && event.key === Qt.Key_Home)
                        root.cursor = 0;
                    else if (search.text === "" && event.key === Qt.Key_End)
                        root.cursor = Math.max(0, root.shown.length - 1);
                    else if (intent === "left" || intent === "prev")
                        root.move(-1);
                    else if (intent === "right" || intent === "next")
                        root.move(1);
                    else if (intent === "up")
                        root.move(-row);
                    else if (intent === "down")
                        root.move(row);
                    else if (intent === "accept")
                        root.choose(root.cursor);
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

        // The deck and the name lie on top of the shortcut sheet and cross-fade with it,
        // so the panel never changes size when the sheet opens
        Item {
            Layout.fillWidth: true
            Layout.fillHeight: true
            Layout.topMargin: Tokens.spaceLg

            ColumnLayout {
                anchors.fill: parent
                spacing: 0
                opacity: root.showHelp ? 0 : 1
                visible: opacity > 0.01

                Behavior on opacity {
                    NumberAnimation {
                        duration: Tokens.fadeMs
                    }
                }

                Item {
                    Layout.fillWidth: true
                    Layout.preferredHeight: root.stageH

                    WallGrid {
                        anchors.fill: parent
                        // The two views fade into each other
                        opacity: Wallpapers.gridView ? 1 : 0
                        visible: opacity > 0.01
                        enabled: Wallpapers.gridView

                        Behavior on opacity {
                            NumberAnimation {
                                duration: Tokens.baseMs
                            }
                        }
                        entries: root.shown
                        cursor: root.cursor
                        currentPath: Wallpapers.currentPath
                        favourites: Wallpapers.favourites
                        onPicked: index => root.cursor = index
                        onApplied: index => root.choose(index)
                        titleOf: path => Wallpapers.nameOf(path)
                    }
                    WallDeck {
                        id: deck

                        anchors.fill: parent
                        opacity: Wallpapers.gridView ? 0 : 1
                        visible: opacity > 0.01
                        enabled: !Wallpapers.gridView

                        Behavior on opacity {
                            NumberAnimation {
                                duration: Tokens.baseMs
                            }
                        }
                        cardW: Math.round(root.contentW * 0.62)
                        model: root.shown
                        cursor: root.cursor
                        currentPath: Wallpapers.currentPath
                        favourites: Wallpapers.favourites
                        reveal: root.reveal
                        onPicked: index => root.cursor = index
                        onApplied: index => root.choose(index)
                    }

                    Label {
                        anchors.centerIn: parent
                        visible: root.selected === null
                        text: root.favOnly && Wallpapers.favourites.length === 0 ? "No favourites yet  ·  Ctrl+L marks one" : Wallpapers.scanned ? (Wallpapers.list.length > 0 ? "No match" : "No wallpapers in " + Config.wallpaperDir.replace(Config.home, "~")) : "Looking…"
                        color: Tokens.dim
                    }
                }

                // Its name, facts and colours, and the button that uses it. See-through when
                // there is nothing to show, so the panel keeps its height
                WallInfo {
                    id: card

                    readonly property bool inUse: root.selected !== null && root.selected.path === Wallpapers.currentPath

                    Layout.fillWidth: true
                    Layout.topMargin: Tokens.spaceLg
                    opacity: root.selected !== null ? 1 : 0
                    enabled: root.selected !== null
                    name: root.selected ? Wallpapers.nameOf(root.selected.path) : ""
                    note: (root.cursor + 1) + " of " + root.shown.length + (inUse ? "  ·  in use" : (Wallpapers.trying ? "  ·  previewing, ↵ to keep" : ""))
                    noteColor: inUse ? Tokens.ok : Tokens.dim
                    used: inUse
                    favourite: root.selected !== null && Wallpapers.favourites.indexOf(root.selected.path) >= 0
                    resolution: root.selected?.dims ?? ""
                    size: Wallpapers.sizeOf(root.selected?.bytes ?? 0)
                    colors: root.selected ? root.selected.palette : []
                    onFavouriteClicked: {
                        root.toggleFavourite();
                        search.field.forceActiveFocus();
                    }
                    onUseClicked: root.choose(root.cursor)
                    onColorPicked: color => {
                        Wallpapers.copy(color);
                        root.said = "Copied " + color;
                        saidTimer.restart();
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
