// What the music surface shows: which list is up (albums, tracks, queue, online, playlists),
// the rows of it for what is typed, and the words for a row. It holds the places you have
// stepped into (an album you opened, a playlist) and the "add to which playlist?" mode.
// It only reads; MusicActions is what changes things.
import QtQuick
import qs.services

QtObject {
    id: root

    // 0 albums, 1 tracks, 2 queue, 3 online, 4 playlists
    property int tab: 0
    property string query: ""
    property int cursor: 0
    // Online: an album, playlist or artist you are inside, { item, title, items, playlist }
    property var opened: null
    // Playlists: the one you are inside ("" = the list of lists) and its songs
    property string listOpen: ""
    property var listTracks: []
    // Picking a playlist to add songs to: the songs, the list you came from, what you typed
    property var pickFor: []
    property int pickBack: 0
    property string pickQuery: ""

    readonly property var tabNames: ["Albums", "Tracks", "Queue", "Online", "Playlists"]
    readonly property bool picking: pickFor.length > 0
    readonly property var items: build(tab, query, opened, listOpen, listTracks, MusicLibrary.albums, MusicLibrary.tracks, Music.queue, MusicNet.results, MusicNet.history, MusicLists.lists)
    readonly property var picked: cursor >= 0 && cursor < items.length ? items[cursor] : null

    readonly property string emptyText: {
        const home = Config.musicDir.replace(Config.home, "~");
        if (tab === 2)
            return MusicQueue.resumable ? "Press Enter to pick up " + MusicQueue.resumeTitle : "The queue is empty";
        if (tab === 3) {
            if (opened !== null)
                return "Nothing matches";
            if (MusicNet.busy)
                return "Searching…";
            if (MusicNet.error !== "")
                return MusicNet.error;
            return query === "" ? "Type to search YouTube Music" : "No results";
        }
        if (tab === 4)
            return listOpen !== "" ? "This playlist is empty" : "No playlists yet. Type a name and press Enter to make one";
        if (Music.failed)
            return "mpv did not start. Is it installed?";
        if (!MusicLibrary.scanned)
            return "Reading " + home + "…";
        return query !== "" ? "Nothing matches" : "No music in " + home;
    }

    onQueryChanged: syncOnline()
    onTabChanged: syncOnline()

    // The online list follows what is typed
    function syncOnline(): void {
        if (tab === 3 && opened === null)
            MusicNet.setQuery(query);
    }

    function setTab(i: int): void {
        tab = Math.max(0, Math.min(tabNames.length - 1, i));
        cursor = tab === 2 ? Math.max(0, MusicQueue.currentIndex()) : 0;
    }

    function move(delta: int): void {
        if (items.length === 0)
            return;
        cursor = Math.max(0, Math.min(items.length - 1, cursor + delta));
        // Near the end of the results: ask for the next page
        if (tab === 3 && opened === null && cursor >= items.length - 3)
            MusicNet.loadMore();
    }

    function jumpToPlaying(): void {
        for (let i = 0; i < items.length; i++) {
            if (isPlaying(items[i])) {
                cursor = i;
                return;
            }
        }
    }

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

    function build(which: int, q: string, open: var, listName: string, listSongs: var, albums: var, tracks: var, queue: var, results: var, history: var, lists: var): var {
        if (which === 0)
            return rank(albums, a => a.album + " " + a.artist, q);
        if (which === 1)
            return rank(tracks, t => t.title + " " + t.artist + " " + t.album, q);
        if (which === 2) {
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
        if (which === 3) {
            if (open !== null)
                return rank(open.items, r => r.artist + " " + r.album + " " + r.title, q);
            if (q === "")
                return history.map(h => ({
                            "key": "r:" + h,
                            "kind": "recent",
                            "title": h,
                            "artist": "",
                            "album": "",
                            "path": ""
                        }));
            return results;
        }
        if (listName !== "")
            return rank(listSongs.map(t => Object.assign({
                        "kind": "song"
                    }, t)), t => t.artist + " " + t.album + " " + t.title, q);
        const out = [];
        let exact = false;
        for (const l of lists) {
            if (q !== "" && l.name.toLowerCase() === q.toLowerCase())
                exact = true;
            if (q !== "" && Fuzzy.score(l.name, q) < 0)
                continue;
            out.push({
                "key": "l:" + l.name,
                "kind": "list",
                "name": l.name,
                "title": l.name,
                "count": l.count,
                "path": ""
            });
        }
        // A name that matches nothing can be made into a playlist
        if (q !== "" && !exact)
            out.push({
                "key": "new:" + q,
                "kind": "new",
                "name": q,
                "title": "New playlist  “" + q + "”",
                "count": 0,
                "path": ""
            });
        return out;
    }

    function isPlaying(m: var): bool {
        if (!Music.hasTrack)
            return false;
        if (tab === 0)
            return (MusicLibrary.byPath[Music.path] || {}).key === m.key;
        return tab === 2 ? m.current === true : (m.path !== "" && m.path === Music.path);
    }

    function titleOf(m: var): string {
        return tab === 0 ? m.album : m.title;
    }

    function subOf(m: var): string {
        if (tab === 0)
            return (m.artist || "Unknown artist") + "  ·  " + m.count + (m.count === 1 ? " track" : " tracks");
        if (tab < 3)
            return tab === 1 && m.album !== "" ? m.artist + "  ·  " + m.album : m.artist;
        const k = m.kind || "song";
        if (k === "list")
            return m.count + (m.count === 1 ? " song" : " songs");
        if (k === "new")
            return "Press Enter to create it";
        if (k === "album")
            return m.artist + (m.year ? "  ·  " + m.year : "");
        if (k === "playlist")
            return m.artist + (m.count ? "  ·  " + m.count + " songs" : "");
        return m.album !== "" && m.artist !== "" ? m.artist + "  ·  " + m.album : m.artist;
    }

    // The note at the right of a row: the place in the queue, or a heart, a download tick
    // and the length for a song, or what kind of thing it is
    function metaOf(m: var): string {
        if (tab === 2)
            return String(m.idx + 1);
        if (tab === 0)
            return "";
        const k = m.kind || "song";
        if (k === "song" || tab === 1) {
            const len = m.duration > 0 ? Music.fmt(m.duration) : "";
            return (MusicLists.isLiked(m.path) ? "♥ " : "") + (MusicDownloads.downloaded(m.path) ? "✓ " : "") + len;
        }
        if (k === "recent")
            return "recent";
        if (k === "album" || k === "playlist" || k === "artist")
            return k === "album" && m.type ? m.type : k.charAt(0).toUpperCase() + k.slice(1);
        return "";
    }

    // What a row stands for, as entries the player can queue
    function entriesOf(m: var): var {
        if (m === null)
            return [];
        if (tab === 0)
            return m.tracks;
        if (!m.path)
            return [];
        return [Music.lookup(m.path) || MusicLists.entry(m)];
    }
}
