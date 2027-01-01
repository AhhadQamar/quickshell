// The music player, in two views. It opens on the player: the cover, what plays and the
// transport. Tab, an arrow or just typing opens the library: a small player on top, then five
// lists you can search (albums, tracks, the queue, YouTube Music, your playlists). Enter
// plays, Shift+Enter queues, Alt+Enter plays next, Ctrl+Enter steps in. Esc walks back to the
// player. The shortcuts are on the "?" chip (see MusicSheet). What the lists hold is
// MusicBrowser's business, what a row does is MusicActions', what a key does is MusicKeys';
// this file draws the panel.
// Ctrl+Y (or the ≡ chip) shows the lyrics of the song that plays over the cover.
import QtQuick
import QtQuick.Layouts
import qs.core
import qs.components
import qs.services
import qs.host

Surface {
    id: root

    property bool showHelp: false
    // "now" (the player) or "library"
    property string view: "now"
    // Adding what plays to a playlist came from the player, so it goes back there
    property bool pickFromPlayer: false
    // Text is in the search field (the query is it trimmed)
    readonly property bool typed: search.text !== ""
    // A short message in the header (what just happened)
    property string note: ""
    readonly property bool lyricsOn: MusicLyrics.viewing
    // Which line plain lyrics are scrolled to
    property real lyricsScroll: 0
    readonly property string query: search.text.trim()

    focusItem: search.field
    title: "Music"
    modal: true
    readonly property int rowH: 50
    // The list is as tall as what is in it, between three rows and six
    readonly property int shownRows: Math.max(3, Math.min(6, browser.items.length))
    preferredWidth: 590
    preferredHeight: 2 * Tokens.panelPad + Tokens.headerH + Tokens.spaceLg + (view === "now" ? nowView.implicitHeight : libraryView.implicitHeight)

    readonly property string status: {
        if (note !== "")
            return note;
        if (browser.picking)
            return "Add " + browser.pickFor.length + (browser.pickFor.length === 1 ? " song" : " songs") + " to…";
        if (MusicDownloads.active)
            return "Downloading " + MusicDownloads.count + "  ·  " + Math.round(MusicDownloads.pct) + "%";
        if (MusicSleep.minutes > 0)
            return "Sleep in " + MusicSleep.leftText();
        if (MusicLibrary.scanning)
            return "Scanning…";
        return MusicLibrary.tracks.length + " tracks";
    }

    readonly property string placeholder: {
        if (browser.tab === 3)
            return browser.opened !== null ? "Filter  ·  " + browser.opened.title : "Search YouTube Music  ·  " + MusicNet.kindLabel;
        if (browser.tab === 4)
            return browser.listOpen !== "" ? "Filter  ·  " + browser.listOpen : (browser.picking ? "Pick one, or type a new name" : "Search playlists");
        return "Search " + browser.tabNames[browser.tab].toLowerCase();
    }

    function say(text: string, ms: int): void {
        note = text;
        noteTimer.interval = ms;
        noteTimer.restart();
    }

    function syncList(): void {
        list.currentIndex = Qt.binding(() => list.cursor);
        list.positionViewAtIndex(browser.cursor, ListView.Contain);
    }

    function showLibrary(): void {
        MusicLyrics.viewing = false;
        view = "library";
    }

    function showPlayer(): void {
        search.text = "";
        view = "now";
    }

    function addToPlaylist(): void {
        const fromPlayer = view === "now";
        actions.pickSel();
        if (browser.picking && fromPlayer) {
            pickFromPlayer = true;
            showLibrary();
        }
    }

    function toggleLyrics(): void {
        if (MusicLyrics.viewing) {
            MusicLyrics.viewing = false;
        } else if (Music.hasTrack) {
            showPlayer();
            lyricsScroll = 0;
            MusicLyrics.viewing = true;
        } else {
            say("Nothing playing", 2500);
        }
    }

    // In synced lyrics the arrows move the timing: down = later, up = earlier, a quarter second a press,
    // kept for the song. In plain lyrics they scroll.
    function moveLyrics(delta: int): void {
        if (!MusicLyrics.synced) {
            lyricsScroll = Math.max(0, Math.min(Math.max(0, MusicLyrics.lines.length - 1), lyricsScroll + delta));
            return;
        }
        const off = MusicLyrics.nudge(-0.25 * (delta > 0 ? 1 : -1));
        say(off === 0 ? "Lyrics in time" : "Lyrics " + Math.abs(off).toFixed(2) + " s " + (off > 0 ? "earlier" : "later"), 2500);
    }

    // Esc steps out of one thing at a time: the help, the lyrics, adding to a playlist, what
    // you are inside, what you typed, the library, and then the panel
    function stepOut(): void {
        if (showHelp)
            showHelp = false;
        else if (lyricsOn)
            MusicLyrics.viewing = false;
        else if (view === "now")
            closeRequested();
        else if (actions.cancelPick() || actions.goBack())
            return;
        else if (search.text !== "")
            search.text = "";
        else
            showPlayer();
    }

    Component.onCompleted: {
        if (!MusicLibrary.scanned)
            MusicLibrary.scan();
        // The bar's lyric line asked for the panel to open on the lyrics
        if (MusicLyrics.viewRequest) {
            MusicLyrics.viewRequest = false;
            if (Music.hasTrack) {
                lyricsScroll = 0;
                MusicLyrics.viewing = true;
            }
        }
    }

    MusicBrowser {
        id: browser

        query: root.query
    }

    MusicActions {
        id: actions

        b: browser
        onPlayer: root.view === "now"
        onSaid: (text, ms) => root.say(text, ms)
        onSearchSet: text => search.text = text
    }

    MusicKeys {
        id: keys

        panel: root
        b: browser
        actions: actions
    }

    Connections {
        target: search

        function onTextChanged(): void {
            browser.cursor = 0;
            if (search.text !== "" && root.view === "now")
                root.showLibrary();
        }
    }

    Connections {
        target: browser

        function onCursorChanged(): void {
            list.positionViewAtIndex(browser.cursor, ListView.Contain);
        }

        // A new set of rows puts the list's own selection back at the top, even when the
        // cursor has not changed: bind it again
        function onItemsChanged(): void {
            Qt.callLater(root.syncList);
        }

        function onPickingChanged(): void {
            if (!browser.picking && root.pickFromPlayer) {
                root.pickFromPlayer = false;
                root.showPlayer();
            }
        }
    }

    Connections {
        target: Music

        function onPlaybackFailed(message: string, remote: bool): void {
            root.say("Could not play: " + message, 5000);
        }
    }

    Timer {
        id: noteTimer

        onTriggered: root.note = ""
    }

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: Tokens.panelPad
        spacing: 0

        PanelHeader {
            title: "Music"
            status: root.status
            statusColor: root.note !== "" ? Tokens.accent : Tokens.dim
            helpOn: root.showHelp
            onHelpToggled: {
                root.showHelp = !root.showHelp;
                search.field.forceActiveFocus();
            }

            Pill {
                anchors.verticalCenter: parent.verticalCenter
                text: root.view === "now" ? "Library" : "Player"
                onClicked: {
                    root.view === "now" ? root.showLibrary() : root.showPlayer();
                    search.field.forceActiveFocus();
                }
            }
            Chip {
                size: 26
                text: "≡"
                active: root.lyricsOn
                visible: Music.hasTrack
                onClicked: {
                    root.toggleLyrics();
                    search.field.forceActiveFocus();
                }
            }
            Chip {
                size: 26
                icon: Icons.refresh
                onClicked: MusicLibrary.scan()
            }
        }

        // The two views and the shortcut sheet lie on top of each other
        Item {
            Layout.fillWidth: true
            Layout.fillHeight: true
            Layout.topMargin: Tokens.spaceLg

            // The player
            Card {
                id: nowView

                anchors.left: parent.left
                anchors.right: parent.right
                reveal: root.reveal
                // See-through, not hidden: a hidden layout forgets its height
                opacity: root.view === "now" && !root.showHelp ? Math.min(1, root.reveal * 3) : 0
                enabled: root.view === "now"
                z: root.view === "now" ? 1 : 0

                Item {
                    Layout.fillWidth: true
                    Layout.margins: Tokens.spaceLg
                    implicitHeight: player.implicitHeight

                    NowPlaying {
                        id: player

                        width: parent.width
                        title: Music.title
                        artist: Music.artist
                        album: Music.album
                        cover: Music.cover
                        position: Music.position
                        duration: Music.duration
                        hasTrack: Music.hasTrack
                        playing: Music.playing
                        shuffle: Music.shuffle
                        repeat: Music.repeat
                        onSeek: sec => Music.seekTo(sec)
                        onPlayPause: Music.playPause()
                        onPrev: Music.prev()
                        onNext: Music.next()
                        onShuffleClicked: Music.toggleShuffle()
                        onRepeatClicked: Music.cycleRepeat()
                    }

                    // Over the cover, as big as it is
                    Rectangle {
                        x: (parent.width - width) / 2
                        width: player.coverSize
                        height: player.coverSize
                        radius: Tokens.rowR + 4
                        color: Tokens.surface
                        border.width: 1
                        border.color: Tokens.outlineHi
                        opacity: root.lyricsOn ? 1 : 0
                        visible: opacity > 0.01

                        Behavior on opacity {
                            NumberAnimation {
                                duration: Tokens.fadeMs
                            }
                        }

                        MusicLyricsView {
                            anchors.fill: parent
                            anchors.margins: 1
                            lines: MusicLyrics.lines
                            synced: MusicLyrics.synced
                            current: MusicLyrics.index
                            scroll: root.lyricsScroll
                            emptyText: MusicLyrics.emptyText
                            onSeek: sec => Music.seekTo(sec)
                            onScrolled: delta => root.moveLyrics(delta)
                        }
                    }
                }
            }

            // The library. While the player is up it is only see-through, not hidden: the
            // search field in it keeps the keyboard
            ColumnLayout {
                id: libraryView

                anchors.left: parent.left
                anchors.right: parent.right
                spacing: Tokens.spaceMd
                opacity: root.view === "library" && !root.showHelp ? 1 : 0

                MusicStrip {
                    enabled: root.view === "library"
                    Layout.fillWidth: true
                    title: Music.title
                    artist: Music.artist
                    progress: player.progress
                    hasTrack: Music.hasTrack
                    playing: Music.playing
                    onSeek: part => Music.seekTo(part * Music.duration)
                    onPlayPause: Music.playPause()
                    onPrev: Music.prev()
                    onNext: Music.next()
                    onOpened: root.showPlayer()
                }

                SearchPill {
                    id: search

                    Layout.fillWidth: true
                    led: MusicNet.busy && browser.tab === 3
                    placeholder: root.placeholder
                    trailing: root.query !== "" ? browser.items.length + "" : ""
                    onKeyPressed: event => keys.handle(event)
                }

                RowLayout {
                    Layout.fillWidth: true
                    enabled: root.view === "library"
                    spacing: 0

                    Repeater {
                        model: browser.tabNames

                        delegate: TabText {
                            required property int index
                            required property string modelData

                            Layout.fillWidth: true
                            text: modelData
                            active: browser.tab === index
                            onClicked: browser.setTab(index)
                        }
                    }
                }

                Card {
                    enabled: root.view === "library"
                    reveal: root.reveal
                    at: 1
                    gap: Tokens.spaceSm

                    // Where you are, when you have stepped into something
                    RowLayout {
                        Layout.fillWidth: true
                        Layout.margins: Tokens.spaceXs
                        visible: browser.inside !== ""
                        spacing: Tokens.spaceMd

                        Chip {
                            size: 24
                            text: "‹"
                            onClicked: actions.goBack()
                        }
                        Label {
                            Layout.fillWidth: true
                            text: browser.inside
                            font.weight: Font.DemiBold
                            elide: Text.ElideRight
                        }
                        Pill {
                            text: "Play all"
                            active: true
                            onClicked: actions.playAll()
                        }
                    }

                    SelectList {
                        id: list

                        Layout.fillWidth: true
                        Layout.preferredHeight: root.shownRows * (root.rowH + 2)
                        rowHeight: root.rowH
                        model: browser.items
                        cursor: browser.cursor
                        reveal: root.reveal
                        empty: browser.emptyText
                        onHoverIndex: index => browser.cursor = index
                        highlight: WashHighlight {}

                        delegate: PanelRow {
                            id: row

                            required property var modelData

                            onClicked: {
                                browser.cursor = index;
                                actions.activate();
                            }

                            MusicRow {
                                anchors.fill: parent
                                title: browser.titleOf(row.modelData)
                                sub: browser.subOf(row.modelData)
                                meta: browser.metaOf(row.modelData)
                                playing: browser.isPlaying(row.modelData)
                                live: Music.playing
                                openable: browser.canOpen(row.modelData)
                                onOpened: {
                                    browser.cursor = row.index;
                                    actions.open();
                                }
                            }
                        }
                    }

                    // What can be done with the chosen row. Its room is kept when there is
                    // nothing, so the panel does not jump as you move
                    Row {
                        Layout.fillWidth: true
                        Layout.preferredHeight: 22
                        Layout.leftMargin: Tokens.spaceXs
                        spacing: Tokens.spaceSm

                        Repeater {
                            model: browser.offers()

                            delegate: Pill {
                                required property var modelData

                                text: modelData.label
                                onClicked: actions.offer(modelData.id)
                            }
                        }
                    }
                }
            }

            MusicSheet {
                anchors.horizontalCenter: parent.horizontalCenter
                opacity: root.showHelp ? 1 : 0
                visible: opacity > 0.01

                Behavior on opacity {
                    NumberAnimation {
                        duration: Tokens.fadeMs
                    }
                }
            }
        }
    }
}
