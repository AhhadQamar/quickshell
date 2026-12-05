// The music player: what plays and how far it has got on top, then three lists you can
// search: albums, tracks and the queue. Enter plays, Shift+Enter queues, Alt+Enter plays next.
// Shortcuts are not printed here; the "?" chip shows them (see ShortcutSheet).
// Phase 1 of the port: the library and the queue. Lyrics, YouTube search, downloads and
// playlists of the old player are not here yet (docs/IPC.md).
import QtQuick
import QtQuick.Layouts
import qs.core
import qs.components
import qs.services
import qs.host

Surface {
    id: root

    // 0 albums, 1 tracks, 2 queue
    property int tab: 0
    property int cursor: 0
    property bool showHelp: false
    // A short message in the header (a song that would not play)
    property string note: ""
    readonly property string query: search.text.trim()
    readonly property var items: build(tab, query, MusicLibrary.albums, MusicLibrary.tracks, Music.queue)
    readonly property var picked: cursor >= 0 && cursor < items.length ? items[cursor] : null
    readonly property var tabNames: ["Albums", "Tracks", "Queue"]

    readonly property string emptyText: {
        if (tab === 2)
            return MusicQueue.resumable ? "Press Enter to pick up " + MusicQueue.resumeTitle : "The queue is empty";
        if (Music.failed)
            return "mpv did not start. Is it installed?";
        if (!MusicLibrary.scanned)
            return "Reading " + Config.musicDir.replace(Config.home, "~") + "…";
        return query !== "" ? "Nothing matches" : "No music in " + Config.musicDir.replace(Config.home, "~");
    }

    focusItem: search.field
    title: "Music"
    modal: true
    preferredWidth: Tokens.stageW
    // The header, the player, the tab row and five rows of the list, always, so the panel
    // keeps its size while you search
    preferredHeight: Tokens.panelPad * 2 + Tokens.headerH + 72 + 30 + 3 * Tokens.spaceLg + 5 * (Tokens.rowH + 2)

    function rank(list: var, textOf: var, q: string): var {
        if (q === "")
            return list.slice(0, 1000);
        const scored = [];
        for (const it of list) {
            const s = Fuzzy.score(textOf(it), q);
            if (s >= 0)
                scored.push({
                    "it": it,
                    "s": s
                });
        }
        scored.sort((a, b) => b.s - a.s);
        return scored.slice(0, 1000).map(x => x.it);
    }

    function build(which: int, q: string, albums: var, tracks: var, queue: var): var {
        if (which === 0)
            return rank(albums, a => a.album + " " + a.artist, q);
        if (which === 1)
            return rank(tracks, t => t.title + " " + t.artist + " " + t.album, q);
        const rows = queue.map((e, i) => {
            const m = Music.lookup(e.filename);
            return {
                "idx": i,
                "path": e.filename,
                "title": m ? m.title : Music.baseName(e.filename),
                "artist": m ? m.artist : "",
                "current": e.current
            };
        });
        return q === "" ? rows : rank(rows, r => r.title + " " + r.artist, q);
    }

    function isPlaying(m: var): bool {
        if (!Music.hasTrack)
            return false;
        if (tab === 0)
            return (MusicLibrary.byPath[Music.path] || {}).key === m.key;
        return tab === 1 ? m.path === Music.path : m.current === true;
    }

    function titleOf(m: var): string {
        return tab === 0 ? m.album : m.title;
    }

    function subOf(m: var): string {
        if (tab === 0)
            return (m.artist || "Unknown artist") + "  ·  " + m.count + (m.count === 1 ? " track" : " tracks");
        return tab === 1 && m.album !== "" ? m.artist + "  ·  " + m.album : m.artist;
    }

    // What the chosen row stands for, as entries the player can queue
    function entriesOf(m: var): var {
        if (m === null)
            return [];
        if (tab === 0)
            return m.tracks;
        return [tab === 1 ? m : (Music.lookup(m.path) || {
                    "path": m.path,
                    "title": m.title
                })];
    }

    function setTab(i: int): void {
        tab = Math.max(0, Math.min(2, i));
        cursor = tab === 2 ? Math.max(0, MusicQueue.currentIndex()) : 0;
        list.positionViewAtIndex(cursor, ListView.Contain);
    }

    function move(delta: int): void {
        if (items.length === 0)
            return;
        cursor = Math.max(0, Math.min(items.length - 1, cursor + delta));
        list.positionViewAtIndex(cursor, ListView.Contain);
    }

    function jumpToPlaying(): void {
        for (let i = 0; i < items.length; i++) {
            if (isPlaying(items[i])) {
                cursor = i;
                list.positionViewAtIndex(i, ListView.Center);
                return;
            }
        }
    }

    function activate(): void {
        if (tab === 2 && Music.queue.length === 0)
            MusicQueue.resume();
        else if (picked === null)
            return;
        else if (tab === 0)
            MusicQueue.playEntries(picked.tracks, 0);
        else if (tab === 1)
            MusicQueue.playEntries(items, cursor);
        else
            MusicQueue.jumpTo(picked.idx);
    }

    function moveEntry(dir: int): void {
        if (tab !== 2 || picked === null || query !== "")
            return;
        const to = picked.idx + dir;
        if (to < 0 || to >= Music.queue.length)
            return;
        MusicQueue.move(picked.idx, dir > 0 ? picked.idx + 2 : picked.idx - 1);
        cursor = to;
    }

    // Keys that hold Ctrl, Alt or Shift; returns true when the key was one of them
    function chord(event: var): bool {
        const k = event.key;
        const ctrl = (event.modifiers & Qt.ControlModifier) !== 0;
        const alt = (event.modifiers & Qt.AltModifier) !== 0;
        const shift = (event.modifiers & Qt.ShiftModifier) !== 0;
        if (ctrl && !alt) {
            if (k === Qt.Key_Space)
                Music.playPause();
            else if (k === Qt.Key_M)
                Music.toggleMute();
            else if (k === Qt.Key_S)
                Music.toggleShuffle();
            else if (k === Qt.Key_R)
                Music.cycleRepeat();
            else if (k === Qt.Key_E)
                MusicSleep.cycle();
            else if (k === Qt.Key_J)
                jumpToPlaying();
            else if (k === Qt.Key_Z)
                MusicQueue.undoRemove();
            else if (k >= Qt.Key_1 && k <= Qt.Key_3)
                setTab(k - Qt.Key_1);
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
                moveEntry(-1);
            else if (k === Qt.Key_Down)
                moveEntry(1);
            else if (k === Qt.Key_Return || k === Qt.Key_Enter)
                MusicQueue.playNext(entriesOf(picked));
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
            else if (k === Qt.Key_Return || k === Qt.Key_Enter)
                MusicQueue.enqueueEntries(entriesOf(picked));
            else
                return false;
            return true;
        }
        return false;
    }

    function handleKey(event: var): void {
        const k = event.key;
        const empty = search.text === "";
        const intent = Nav.read(event, true);
        if (k === Qt.Key_Escape) {
            if (showHelp)
                showHelp = false;
            else if (!empty)
                search.text = "";
            else
                closeRequested();
        } else if (showHelp) {
            // While the sheet is up only "?" and Esc do anything
            if (event.text !== "?")
                event.accepted = true;
            else
                showHelp = false;
        } else if (event.text === "?" && empty)
            showHelp = true;
        else if (chord(event)) {
            // handled
        } else if (intent === "up" || intent === "prev")
            move(-1);
        else if (intent === "down" || intent === "next")
            move(1);
        else if ((intent === "left" || intent === "right") && empty)
            setTab(tab + (intent === "right" ? 1 : -1));
        else if (intent === "accept")
            activate();
        else if (k === Qt.Key_PageDown)
            move(5);
        else if (k === Qt.Key_PageUp)
            move(-5);
        else if (k === Qt.Key_Space && empty && Nav.plain(event))
            Music.playPause();
        else if (k === Qt.Key_Delete && tab === 2 && picked !== null)
            MusicQueue.remove(picked.idx);
        else
            return;
        event.accepted = true;
    }

    Component.onCompleted: {
        if (!MusicLibrary.scanned)
            MusicLibrary.scan();
    }

    Connections {
        target: search

        function onTextChanged(): void {
            root.cursor = 0;
        }
    }

    Connections {
        target: Music

        function onPlaybackFailed(message: string, remote: bool): void {
            root.note = "Could not play: " + message;
            noteTimer.restart();
        }
    }

    Timer {
        id: noteTimer

        interval: 5000
        onTriggered: root.note = ""
    }

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: Tokens.panelPad
        spacing: 0

        PanelHeader {
            title: "Music"
            status: root.note !== "" ? root.note : (MusicSleep.minutes > 0 ? "Sleep in " + MusicSleep.leftText() : (MusicLibrary.scanning ? "Scanning…" : MusicLibrary.tracks.length + " tracks"))
            statusColor: root.note !== "" ? Tokens.critical : (MusicSleep.minutes > 0 ? Tokens.accent : Tokens.dim)
            helpOn: root.showHelp
            onHelpToggled: root.showHelp = !root.showHelp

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
            spacing: Tokens.spaceMd

            Repeater {
                model: root.tabNames

                delegate: TabPill {
                    required property int index
                    required property string modelData

                    text: modelData
                    active: root.tab === index
                    onClicked: root.setTab(index)
                }
            }
            SearchPill {
                id: search

                Layout.fillWidth: true
                led: true
                placeholder: "Search " + root.tabNames[root.tab].toLowerCase()
                trailing: root.query !== "" ? root.items.length + "" : ""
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
                model: root.items
                cursor: root.cursor
                reveal: root.reveal
                empty: root.emptyText
                onHoverIndex: index => root.cursor = index

                Behavior on opacity {
                    NumberAnimation {
                        duration: Tokens.fadeMs
                    }
                }

                delegate: PanelRow {
                    id: row

                    required property var modelData

                    onClicked: {
                        root.cursor = index;
                        root.activate();
                    }

                    MusicRow {
                        anchors.fill: parent
                        title: root.titleOf(row.modelData)
                        sub: root.subOf(row.modelData)
                        meta: root.tab === 2 ? String(row.modelData.idx + 1) : ""
                        playing: root.isPlaying(row.modelData)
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
