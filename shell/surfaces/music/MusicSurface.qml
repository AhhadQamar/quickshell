// The music player: what plays and how far it has got on top, then five lists you can
// search: albums, tracks, the queue, YouTube Music, and your playlists. Enter plays,
// Shift+Enter queues, Alt+Enter plays next. The shortcuts are on the "?" chip (see
// MusicSheet). What the lists hold is MusicBrowser's business, what a key does is
// MusicActions'; this file draws the panel and maps keys to them.
// Ctrl+Y (or the ≡ chip) shows the lyrics of the song that plays over the list (services/MusicLyrics).
import QtQuick
import QtQuick.Layouts
import qs.core
import qs.components
import qs.services
import qs.host

Surface {
    id: root

    property bool showHelp: false
    // A short message in the header (what just happened)
    property string note: ""
    readonly property bool lyricsOn: MusicLyrics.viewing
    // Which line plain lyrics are scrolled to
    property real lyricsScroll: 0
    readonly property string query: search.text.trim()

    focusItem: search.field
    title: "Music"
    modal: true
    preferredWidth: Tokens.stageW
    // The header, the player, the tab row and six rows of the list, always, so the panel
    // keeps its size while you search
    preferredHeight: Tokens.panelPad * 2 + Tokens.headerH + 72 + 30 + 3 * Tokens.spaceLg + 6 * (Tokens.rowH + 2)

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

    function toggleLyrics(): void {
        if (MusicLyrics.viewing) {
            MusicLyrics.viewing = false;
        } else if (Music.hasTrack) {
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

    // Keys with Ctrl, Alt or Shift; true when the key was one of them
    function chord(event: var): bool {
        const k = event.key;
        const enter = k === Qt.Key_Return || k === Qt.Key_Enter;
        const ctrl = (event.modifiers & Qt.ControlModifier) !== 0;
        const alt = (event.modifiers & Qt.AltModifier) !== 0;
        const shift = (event.modifiers & Qt.ShiftModifier) !== 0;
        if (ctrl && !alt) {
            if (enter)
                actions.open();
            else if (k === Qt.Key_Space)
                Music.playPause();
            else if (k === Qt.Key_M)
                Music.toggleMute();
            else if (k === Qt.Key_S)
                Music.toggleShuffle();
            else if (k === Qt.Key_R)
                Music.cycleRepeat();
            else if (k === Qt.Key_E)
                MusicSleep.cycle();
            else if (k === Qt.Key_Y)
                toggleLyrics();
            else if (k === Qt.Key_J)
                browser.jumpToPlaying();
            else if (k === Qt.Key_Z)
                MusicQueue.undoRemove();
            else if (k === Qt.Key_L)
                actions.like();
            else if (k === Qt.Key_A)
                actions.pickSel();
            else if (k === Qt.Key_D)
                actions.download(shift);
            else if (k === Qt.Key_T && browser.tab === 3 && browser.opened === null)
                MusicNet.cycleKind();
            else if (k >= Qt.Key_1 && k <= Qt.Key_5)
                browser.setTab(k - Qt.Key_1);
            else
                return false;
            return true;
        }
        if (alt && !ctrl) {
            if (k === Qt.Key_Left)
                Music.prev();
            else if (k === Qt.Key_Right)
                Music.next();
            else if (k === Qt.Key_Up)
                actions.moveEntry(-1);
            else if (k === Qt.Key_Down)
                actions.moveEntry(1);
            else if (enter)
                actions.queueSel("next");
            else
                return false;
            return true;
        }
        if (shift && !ctrl && !alt) {
            if (k === Qt.Key_Left)
                Music.seekBy(-10);
            else if (k === Qt.Key_Right)
                Music.seekBy(10);
            else if (k === Qt.Key_Up)
                Music.nudge(1);
            else if (k === Qt.Key_Down)
                Music.nudge(-1);
            else if (enter)
                actions.queueSel("queue");
            else
                return false;
            return true;
        }
        return false;
    }

    // Esc steps out of one thing at a time: the help, adding to a playlist, an album you
    // are inside, what you typed, and then the panel
    function stepOut(): void {
        if (showHelp)
            showHelp = false;
        else if (lyricsOn)
            MusicLyrics.viewing = false;
        else if (actions.cancelPick() || actions.goBack())
            return;
        else if (search.text !== "")
            search.text = "";
        else
            closeRequested();
    }

    function handleKey(event: var): void {
        const k = event.key;
        const empty = search.text === "";
        const intent = Nav.read(event, true);
        if (k === Qt.Key_Escape) {
            stepOut();
        } else if (showHelp) {
            // While the sheet is up only "?" and Esc do anything
            if (event.text !== "?")
                event.accepted = true;
            else
                showHelp = false;
        } else if (event.text === "?" && empty) {
            showHelp = true;
        } else if (chord(event)) {
            // handled
        } else if (intent === "up" || intent === "prev") {
            if (lyricsOn)
                moveLyrics(-1);
            else
                browser.move(-1);
        } else if (intent === "down" || intent === "next") {
            if (lyricsOn)
                moveLyrics(1);
            else
                browser.move(1);
        } else if ((intent === "left" || intent === "right") && empty && !lyricsOn) {
            browser.setTab(browser.tab + (intent === "right" ? 1 : -1));
        } else if (intent === "accept" && !lyricsOn) {
            actions.activate();
        } else if (k === Qt.Key_PageDown) {
            browser.move(5);
        } else if (k === Qt.Key_PageUp) {
            browser.move(-5);
        } else if (k === Qt.Key_Space && empty && Nav.plain(event)) {
            Music.playPause();
        } else if (k === Qt.Key_Backspace && empty && actions.goBack()) {
            // stepped back
        } else if (k === Qt.Key_Delete) {
            actions.remove();
        } else {
            return;
        }
        event.accepted = true;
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
        onSaid: (text, ms) => root.say(text, ms)
        onSearchSet: text => search.text = text
    }

    Connections {
        target: search

        function onTextChanged(): void {
            browser.cursor = 0;
        }
    }

    Connections {
        target: browser

        function onCursorChanged(): void {
            list.positionViewAtIndex(browser.cursor, ListView.Contain);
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
            onHelpToggled: root.showHelp = !root.showHelp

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

        NowPlaying {
            Layout.fillWidth: true
            Layout.topMargin: Tokens.spaceLg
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

        RowLayout {
            Layout.fillWidth: true
            Layout.topMargin: Tokens.spaceLg
            spacing: Tokens.spaceSm

            Repeater {
                model: browser.tabNames

                delegate: TabPill {
                    required property int index
                    required property string modelData

                    text: modelData
                    active: browser.tab === index
                    onClicked: browser.setTab(index)
                }
            }
            SearchPill {
                id: search

                Layout.fillWidth: true
                Layout.leftMargin: Tokens.spaceXs
                led: MusicNet.busy && browser.tab === 3
                placeholder: root.placeholder
                trailing: root.query !== "" ? browser.items.length + "" : ""
                onKeyPressed: event => root.handleKey(event)
            }
        }

        // The list and the shortcut sheet lie on top of each other and cross-fade, so the
        // panel never changes size when the sheet opens
        Item {
            Layout.fillWidth: true
            Layout.fillHeight: true
            Layout.topMargin: Tokens.spaceLg

            SelectList {
                id: list

                anchors.fill: parent
                opacity: root.showHelp ? 0 : 1
                visible: opacity > 0.01
                model: browser.items
                cursor: browser.cursor
                reveal: root.reveal
                empty: browser.emptyText
                onHoverIndex: index => browser.cursor = index

                Behavior on opacity {
                    NumberAnimation {
                        duration: Tokens.fadeMs
                    }
                }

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
                    }
                }
            }

            MusicLyricsView {
                anchors.fill: parent
                opacity: root.lyricsOn && !root.showHelp ? 1 : 0
                visible: opacity > 0.01
                lines: MusicLyrics.lines
                synced: MusicLyrics.synced
                current: MusicLyrics.index
                scroll: root.lyricsScroll
                emptyText: MusicLyrics.emptyText
                onSeek: sec => Music.seekTo(sec)
                onScrolled: delta => root.moveLyrics(delta)

                Behavior on opacity {
                    NumberAnimation {
                        duration: Tokens.fadeMs
                    }
                }
            }

            MusicSheet {
                anchors.fill: parent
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
