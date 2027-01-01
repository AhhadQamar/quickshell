// What the music surface does with the row you chose: play, queue, open, like, download,
// add to a playlist, remove. It changes the services and the browser's places, and says
// what happened through `said`. The surface decides which key calls which.
import QtQuick
import qs.services

QtObject {
    id: root

    required property var b
    // The player is up, not the list: the song keys are about what plays
    property bool onPlayer: false
    // A short message for the header: text, and how long it stays (ms)
    signal said(string text, int ms)
    // The search field should hold this text
    signal searchSet(string text)

    // What a fetch is for: { id, action, item } and { seq, action, name }
    property var fetchTag: null
    property var listTag: null
    property int listSeq: 0
    property bool clearArmed: false
    // Where to land when you step back out
    property int backCursor: 0
    property string backQuery: ""

    function say(text: string, ms: int): void {
        said(text, ms || 3500);
    }

    function songsWord(n: int): string {
        return n + (n === 1 ? " song" : " songs");
    }

    // ---- Fetching the songs of something, then doing `action` --------------------
    // play | queue | next | open | pick | download
    function fetchThen(item: var, action: string): void {
        if (item.kind === "song" || item.kind === "recent")
            return;
        fetchTag = {
            "id": MusicNet.fetchTracks(item.kind, item.id),
            "action": action,
            "item": item
        };
        say("Loading  ·  " + (item.title || ""), 8000);
    }

    function listFetchThen(name: string, action: string): void {
        listSeq++;
        listTag = {
            "seq": listSeq,
            "action": action,
            "name": name
        };
        MusicLists.fetch(name, listSeq);
    }

    function onTracks(id: int, data: var): void {
        const t = fetchTag;
        if (t === null || t.id !== id)
            return;
        fetchTag = null;
        if (t.action === "open")
            openCollection(t.item, data);
        else
            doWith(t.action, data.items.map(e => MusicLists.entry(e)), t.item.title);
    }

    function onTracksFailed(id: int, message: string): void {
        if (fetchTag !== null && fetchTag.id === id) {
            fetchTag = null;
            say(message, 6000);
        }
    }

    function onListFetched(tag: int, name: string, entries: var): void {
        const t = listTag;
        if (t === null || t.seq !== tag)
            return;
        listTag = null;
        if (t.action === "reopen") {
            if (b.listOpen === name)
                b.listTracks = entries;
        } else if (t.action === "open") {
            openList(name, entries);
        } else {
            doWith(t.action, entries, name);
        }
    }

    function doWith(action: string, entries: var, name: string): void {
        if (entries.length === 0) {
            say("Nothing in it");
            return;
        }
        const n = songsWord(entries.length);
        if (action === "play") {
            MusicQueue.playEntries(entries, 0);
            say("Playing  ·  " + name + "  ·  " + n);
        } else if (action === "queue") {
            MusicQueue.enqueueEntries(entries);
            say("Added " + n + " to the end of the queue");
        } else if (action === "next") {
            say(MusicQueue.playNext(entries) ? "Playing next  ·  " + n : "Playing");
        } else if (action === "pick") {
            startPick(entries);
        } else if (action === "download") {
            downloadEntries(entries);
        }
    }

    function openCollection(item: var, data: var): void {
        backCursor = b.cursor;
        backQuery = b.query;
        b.opened = {
            "item": item,
            "title": data.title || item.title,
            "items": data.items,
            "playlist": data.playlist || item.playlist || ""
        };
        searchSet("");
        b.cursor = 0;
        say("Opened  ·  " + (data.title || item.title), 2500);
    }

    function openList(name: string, entries: var): void {
        backCursor = b.cursor;
        b.listOpen = name;
        b.listTracks = entries;
        searchSet("");
        b.cursor = 0;
    }

    // Esc or Backspace: out of an album, out of a playlist. False when there is nowhere to go.
    function goBack(): bool {
        if (b.tab === 0 && b.albumOpen !== null) {
            b.albumOpen = null;
            searchSet(backQuery);
        } else if (b.tab === 3 && b.opened !== null) {
            b.opened = null;
            searchSet(backQuery);
        } else if (b.tab === 4 && b.listOpen !== "") {
            b.listOpen = "";
            b.listTracks = [];
            searchSet("");
        } else {
            return false;
        }
        b.cursor = backCursor;
        return true;
    }

    // ---- Enter, and its relatives --------------------------------------------------
    function activate(): void {
        const c = b.picked;
        if (b.tab === 2) {
            if (Music.queue.length === 0)
                MusicQueue.resume();
            else if (c !== null)
                MusicQueue.jumpTo(c.idx);
        } else if (c === null) {
            return;
        } else if (b.onAlbums) {
            MusicQueue.playEntries(c.tracks, 0);
        } else if (b.tab < 2) {
            MusicQueue.playEntries(b.items, b.cursor);
        } else if (b.tab === 3) {
            activateOnline(c);
        } else {
            activateList(c);
        }
    }

    // Everything in what you are inside, from the top
    function playAll(): void {
        let list = [];
        if (b.tab === 0 && b.albumOpen !== null)
            list = b.albumOpen.tracks;
        else if (b.tab === 3 && b.opened !== null)
            list = b.opened.items.filter(r => r.kind === "song").map(r => MusicLists.entry(r));
        else if (b.tab === 4 && b.listOpen !== "")
            list = b.listTracks;
        doWith("play", list, b.inside);
    }

    function offer(id: string): void {
        if (id === "like")
            like();
        else if (id === "open")
            open();
        else if (id === "pick")
            pickSel();
        else if (id === "download")
            download(false);
        else if (id === "remove")
            remove();
        else
            queueSel(id);
    }

    // This song and the songs after it
    function songsFromHere(): var {
        return b.items.slice(b.cursor).filter(r => r.kind === "song").map(r => MusicLists.entry(r));
    }

    function activateOnline(c: var): void {
        if (c.kind === "recent") {
            searchSet(c.title);
        } else if (c.kind !== "song") {
            fetchThen(c, "play");
        } else {
            const list = songsFromHere();
            MusicQueue.playEntries(list, 0);
            say("Streaming " + songsWord(list.length));
        }
    }

    function activateList(c: var): void {
        if (b.picking) {
            pickList(c);
        } else if (c.kind === "new") {
            MusicLists.create(c.name);
            say("Created  ·  " + c.name);
            searchSet("");
        } else if (c.kind === "list") {
            listFetchThen(c.name, "play");
        } else {
            const list = songsFromHere();
            MusicQueue.playEntries(list, 0);
            say("Playing " + songsWord(list.length));
        }
    }

    // Ctrl+Enter: step into an album, a playlist, an artist
    function open(): void {
        const c = b.picked;
        if (c === null)
            return;
        if (b.onAlbums) {
            backCursor = b.cursor;
            backQuery = b.query;
            b.albumOpen = c;
            searchSet("");
            b.cursor = 0;
        } else if (b.tab === 3 && c.kind !== "song" && c.kind !== "recent")
            fetchThen(c, "open");
        else if (b.tab === 4 && b.listOpen === "" && c.kind === "list" && !b.picking)
            listFetchThen(c.name, "open");
    }

    // Shift+Enter (`action` queue) and Alt+Enter (next)
    function queueSel(action: string): void {
        const c = b.picked;
        if (c === null || b.tab === 2)
            return;
        if (b.tab === 3 && c.kind !== "song" && c.kind !== "recent") {
            fetchThen(c, action);
        } else if (b.tab === 4 && c.kind === "list") {
            listFetchThen(c.name, action);
        } else if (b.tab === 3 && c.kind === "recent") {
            return;
        } else {
            doWith(action, b.entriesOf(c), "");
        }
    }

    function moveEntry(dir: int): void {
        const c = b.picked;
        if (b.tab !== 2 || c === null || b.query !== "")
            return;
        const to = c.idx + dir;
        if (to < 0 || to >= Music.queue.length)
            return;
        MusicQueue.move(c.idx, dir > 0 ? c.idx + 2 : c.idx - 1);
        b.cursor = to;
    }

    // ---- Remove -----------------------------------------------------------------
    function remove(): void {
        const c = b.picked;
        if (c === null)
            return;
        if (b.tab === 3 && c.kind === "recent") {
            MusicNet.forget(c.title);
            say("Forgotten  ·  " + c.title);
        } else if (b.tab === 4 && b.listOpen !== "") {
            MusicLists.removeTrack(b.listOpen, c.path);
            say("Removed from " + b.listOpen);
        } else if (b.tab === 4 && c.kind === "list") {
            removeList(c.name);
        } else if (b.tab === 2) {
            MusicQueue.remove(c.idx);
            say("Removed from the queue  ·  Ctrl+Z undoes", 5000);
        }
    }

    // A playlist goes on the second press
    function removeList(name: string): void {
        if (name === MusicLists.likedName) {
            say("Liked Songs stays");
        } else if (!clearArmed) {
            clearArmed = true;
            armTimer.restart();
            say("Press again to delete  ·  " + name, 3000);
        } else {
            clearArmed = false;
            MusicLists.del(name);
            say("Deleted  ·  " + name);
        }
    }

    // ---- Likes ----------------------------------------------------------------------
    // The highlighted song when a list of songs is up, otherwise what plays
    function likeTarget(): var {
        const c = onPlayer ? null : b.picked;
        const onSongs = b.tab === 1 || (b.tab === 0 && b.albumOpen !== null) || b.tab === 2 || (b.tab === 3 && c !== null && c.kind === "song") || (b.tab === 4 && b.listOpen !== "");
        return c !== null && onSongs && c.path ? MusicLists.entry(Music.lookup(c.path) || c) : MusicLists.playingEntry();
    }

    function like(): void {
        const e = likeTarget();
        if (e === null)
            say("Nothing to like");
        else
            say(MusicLists.toggleLike(e) ? "Added to Liked Songs" : "Removed from Liked Songs");
    }

    // ---- Adding to a playlist ----------------------------------------------------
    // The playlists list with a different Enter: it adds, rather than plays
    function startPick(entries: var): void {
        if (entries.length === 0 || b.picking)
            return;
        b.pickFor = entries;
        b.pickBack = b.tab;
        b.pickQuery = b.query;
        b.listOpen = "";
        b.listTracks = [];
        searchSet("");
        b.setTab(4);
        say("Add " + songsWord(entries.length) + " to…", 6000);
    }

    function endPick(): void {
        const back = b.pickBack;
        const q = b.pickQuery;
        b.pickFor = [];
        b.pickQuery = "";
        searchSet(q);
        b.setTab(back);
    }

    function cancelPick(): bool {
        if (!b.picking)
            return false;
        endPick();
        say("Cancelled");
        return true;
    }

    function pickList(c: var): void {
        if (c.kind !== "list" && c.kind !== "new")
            return;
        const n = b.pickFor.length;
        MusicLists.add(c.name, b.pickFor);
        endPick();
        say("Added " + songsWord(n) + " to " + c.name);
    }

    // Ctrl+A
    function pickSel(): void {
        const c = onPlayer ? null : b.picked;
        if (b.picking)
            return;
        if (c !== null && b.onAlbums)
            startPick(c.tracks);
        else if (c !== null && b.tab === 3 && c.kind !== "song" && c.kind !== "recent")
            fetchThen(c, "pick");
        else if (c !== null && b.tab === 4 && b.listOpen === "" && c.kind === "list")
            listFetchThen(c.name, "pick");
        else if (likeTarget() === null)
            say("Nothing to add");
        else
            startPick([likeTarget()]);
    }

    // ---- Downloads ------------------------------------------------------------------
    function downloadOne(e: var): void {
        if (!Music.isRemote(e.path))
            say("Already on this computer");
        else if (MusicDownloads.downloaded(e.path))
            say("Already downloaded");
        else
            say(MusicDownloads.download(e.path, "track", e.title) ? "Downloading  ·  " + e.title : "Already in the queue");
    }

    function downloadEntries(entries: var): void {
        let n = 0;
        for (const e of entries) {
            if (Music.isRemote(e.path) && !MusicDownloads.downloaded(e.path) && MusicDownloads.download(e.path, "track", e.title))
                n++;
        }
        say(n > 0 ? "Downloading " + songsWord(n) : "Nothing new to download");
    }

    function downloadCollection(item: var, playlist: string): void {
        say(MusicDownloads.download(playlist || ("browse:" + item.id), "album", item.title) ? "Downloading  ·  " + item.title : "Already in the queue");
    }

    // Ctrl+D. `all`: the whole album you are inside, not the highlighted song
    function download(all: bool): void {
        if (onPlayer) {
            const e = MusicLists.playingEntry();
            if (e !== null)
                downloadOne(e);
            return;
        }
        const c = b.picked;
        if (c === null)
            return;
        if (b.tab === 4 && b.listOpen === "") {
            if (c.kind === "list")
                listFetchThen(c.name, "download");
        } else if (c.kind === "album" || c.kind === "playlist") {
            downloadCollection(c, c.playlist);
        } else if (c.kind === "artist") {
            fetchThen(c, "download");
        } else if (all && b.tab === 3 && b.opened !== null) {
            downloadCollection(b.opened.item, b.opened.playlist);
        } else if (c.path) {
            downloadOne(c);
        } else {
            say("Already on this computer");
        }
    }

    property Timer armTimer: Timer {
        interval: 3000
        onTriggered: root.clearArmed = false
    }

    property Connections net: Connections {
        target: MusicNet

        function onTracksReady(id: int, data: var): void {
            root.onTracks(id, data);
        }

        function onTracksFailed(id: int, message: string): void {
            root.onTracksFailed(id, message);
        }
    }

    property Connections lists: Connections {
        target: MusicLists

        function onFetched(tag: int, name: string, entries: var): void {
            root.onListFetched(tag, name, entries);
        }

        function onWritten(name: string): void {
            if (root.b.listOpen === name)
                root.listFetchThen(name, "reopen");
        }
    }
}
