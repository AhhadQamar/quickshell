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
    // The library is as wide as the clipboard
    preferredWidth: view === "now" ? 590 : 720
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

        function onPickedChanged(): void {
            MusicArt.want(browser.artPathOf(browser.picked));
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
                        liked: MusicLists.isLiked(Music.path)
                        nextTitle: browser.upNext?.title ?? ""
                        nextArtist: browser.upNext?.artist ?? ""
                        onLikeClicked: actions.like()
                        onNextOpened: {
                            root.showLibrary();
                            browser.setTab(2);
                        }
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
                    time: Music.fmt(Music.position) + " / " + Music.fmt(Music.duration)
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

                // The lists, as pills with their counts; online, what is searched for at the end
                RowLayout {
                    Layout.fillWidth: true
                    enabled: root.view === "library"
                    spacing: Tokens.spaceSm

                    Repeater {
                        model: browser.tabNames

                        delegate: Pill {
                            required property int index
                            required property string modelData
                            readonly property int count: [MusicLibrary.albums.length, MusicLibrary.tracks.length, Music.queue.length, 0, MusicLists.lists.length][index]

                            text: modelData + (count > 0 ? "  " + count : "")
                            active: browser.tab === index
                            onClicked: browser.setTab(index)
                        }
                    }
                    Item {
                        Layout.fillWidth: true
                    }
                    Pill {
                        visible: browser.tab === 3 && browser.opened === null
                        text: MusicNet.kindLabel
                        onClicked: MusicNet.cycleKind()
                    }
                }

                MusicPanes {
                    Layout.fillWidth: true
                    enabled: root.view === "library"
                    items: browser.items
                    headings: browser.headings
                    describe: m => browser.describe(m)
                    cursor: browser.cursor
                    reveal: root.reveal
                    empty: browser.emptyText
                    live: Music.playing
                    inside: browser.inside
                    place: browser.tab + "\n" + browser.inside + "\n" + root.query
                    onHovered: index => browser.cursor = index
                    onClicked: index => {
                        browser.cursor = index;
                        actions.activate();
                    }
                    onOpened: index => {
                        browser.cursor = index;
                        actions.open();
                    }
                    onBack: actions.goBack()
                    onPlayAll: actions.playAll()

                    MusicDetail {
                        anchors.fill: parent
                        visible: browser.picked !== null
                        cover: browser.coverOf(browser.picked)
                        title: browser.picked ? browser.titleOf(browser.picked) : ""
                        sub: browser.picked ? browser.subOf(browser.picked) : ""
                        facts: browser.factsOf(browser.picked)
                        actions: browser.pillsOf(browser.picked)
                        playLabel: browser.playLabelOf(browser.picked)
                        removeLabel: browser.has("remove") ? (browser.picked?.kind === "recent" ? "Forget" : "Remove") : ""
                        canQueue: browser.has("queue")
                        onPicked: id => actions.offer(id)
                        onPlayPressed: actions.activate()
                        onQueuePressed: actions.queueSel("queue")
                        onRemovePressed: actions.remove()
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
