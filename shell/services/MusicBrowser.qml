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
    // Albums: the one of your own you are inside (null = the list of albums)
    property var albumOpen: null
    readonly property bool onAlbums: tab === 0 && albumOpen === null
    // The name of what you are inside on this list, "" at its top
    readonly property string inside: tab === 0 && albumOpen !== null ? albumOpen.album : (tab === 3 && opened !== null ? opened.title : (tab === 4 ? listOpen : ""))
    // Playlists: the one you are inside ("" = the list of lists) and its songs
    property string listOpen: ""
    property var listTracks: []
    // Picking a playlist to add songs to: the songs, the list you came from, what you typed
    property var pickFor: []
    property int pickBack: 0
    property string pickQuery: ""

    readonly property var tabNames: ["Albums", "Tracks", "Queue", "Online", "Playlists"]
    readonly property bool picking: pickFor.length > 0
    readonly property var items: build(tab, query, albumOpen, opened, listOpen, listTracks, MusicLibrary.albums, MusicLibrary.tracks, Music.queue, MusicNet.results, MusicNet.history, MusicLists.lists)
    readonly property var picked: cursor >= 0 && cursor < items.length ? items[cursor] : null

    // The song after the one that plays, as { title, artist }; null for none
    readonly property var upNext: {
        const q = Music.queue;
        const at = q.findIndex(e => e.current);
        if (at < 0 || Music.repeat === "one")
            return null;
        const e = q[at + 1] ?? (Music.repeat === "all" && q.length > 1 ? q[0] : null);
        if (!e)
            return null;
        const m = Music.lookup(e.filename);
        return {
            "title": m ? m.title : Music.baseName(e.filename),
            "artist": m ? m.artist : ""
        };
    }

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

    function build(which: int, q: string, album: var, open: var, listName: string, listSongs: var, albums: var, tracks: var, queue: var, results: var, history: var, lists: var): var {
        if (which === 0 && album !== null)
            return rank(album.tracks, t => t.title + " " + t.artist, q);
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
        if (onAlbums)
            return (MusicLibrary.byPath[Music.path] || {}).key === m.key;
        return tab === 2 ? m.current === true : (m.path !== "" && m.path === Music.path);
    }

    function titleOf(m: var): string {
        return onAlbums ? m.album : m.title;
    }

    function subOf(m: var): string {
        if (onAlbums)
            return (m.artist || "Unknown artist") + "  ·  " + m.count + (m.count === 1 ? " track" : " tracks");
        if (tab === 0)
            return m.artist;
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
        if (onAlbums)
            return "";
        const k = m.kind || "song";
        if (k === "song" || tab < 2) {
            const len = m.duration > 0 ? Music.fmt(m.duration) : "";
            return (MusicLists.isLiked(m.path) ? "♥ " : "") + (MusicDownloads.downloaded(m.path) ? "✓ " : "") + len;
        }
        if (k === "recent")
            return "recent";
        if (k === "album" || k === "playlist" || k === "artist")
            return k === "album" && m.type ? m.type : k.charAt(0).toUpperCase() + k.slice(1);
        return "";
    }

    // A row that can be stepped into
    function canOpen(m: var): bool {
        if (m === null || picking)
            return false;
        if (onAlbums)
            return true;
        if (tab === 3)
            return opened === null && m.kind !== undefined && m.kind !== "song" && m.kind !== "recent";
        return tab === 4 && listOpen === "" && m.kind === "list";
    }

    // What can be done with the chosen row, as buttons: [{ id, label }]
    function offers(): var {
        const c = picked;
        if (c === null || picking || c.kind === "new" || c.kind === "recent")
            return c !== null && c.kind === "recent" ? [{ "id": "remove", "label": "Forget" }] : [];
        const out = [];
        const add = (id, label) => out.push({
                "id": id,
                "label": label
            });
        if (tab !== 2) {
            add("next", "Play next");
            add("queue", "Queue");
        }
        add("pick", "Add to playlist");
        if (c.path && Music.isRemote(c.path) || c.kind === "album" || c.kind === "playlist" || c.kind === "artist")
            add("download", "Download");
        if (tab === 2 || (tab === 4 && (listOpen !== "" || c.kind === "list")))
            add("remove", "Remove");
        return out;
    }

    // The heading each row goes under: the queue by where it is, your music by artist
    readonly property var headings: {
        if (query !== "")
            return items.map(() => "");
        if (tab === 2) {
            const at = items.findIndex(r => r.current);
            return items.map((r, i) => at < 0 ? "" : (i < at ? "Played" : (i === at ? "Now playing" : "Up next")));
        }
        if (onAlbums || tab === 1)
            return items.map(r => r.artist || "Unknown artist");
        if (tab === 3 && opened === null)
            return items.map(r => r.kind === "recent" ? "Recent searches" : "");
        return items.map(() => "");
    }

    // The file on this computer whose cover stands for a row, "" for none
    function artPathOf(m: var): string {
        if (m === null || m.cover)
            return "";
        const p = m.tracks ? m.tracks[0].path : (m.path || "");
        return p !== "" && !Music.isRemote(p) ? p : "";
    }

    function coverOf(m: var): string {
        if (m === null)
            return "";
        return m.cover || (isPlaying(m) && Music.cover !== "" ? Music.cover : MusicArt.of(artPathOf(m)));
    }

    // A row, as the list shows it
    function describe(m: var): var {
        return {
            "title": titleOf(m),
            "sub": subOf(m),
            "meta": metaOf(m),
            // Rows show only covers that come with them: nothing is read from disk for a row
            "cover": m.cover || "",
            "playing": isPlaying(m),
            "openable": canOpen(m)
        };
    }

    // The tiles under the chosen row's name: [{ name, value }], three at most
    function factsOf(m: var): var {
        if (m === null || m.kind === "recent" || m.kind === "new")
            return [];
        const local = m.path && !Music.isRemote(m.path);
        return [
            ["Tracks", onAlbums || m.kind === "list" || m.kind === "playlist" ? String(m.count || "") : ""],
            ["Year", m.year ? String(m.year) : ""],
            ["Length", m.duration > 0 ? Music.fmt(m.duration) : ""],
            ["Place", tab === 2 ? (m.idx + 1) + " of " + items.length : ""],
            ["From", local || onAlbums ? "This computer" : (m.path ? (MusicDownloads.downloaded(m.path) ? "Downloaded" : "Online") : "")]
        ].filter(f => f[1] !== "").slice(0, 3).map(f => ({
                    "name": f[0],
                    "value": f[1]
                }))
    }

    // The pills under the facts: what the buttons below do not already cover
    function pillsOf(m: var): var {
        const out = offers().filter(o => o.id !== "queue" && o.id !== "remove");
        if (m !== null && m.path && !picking)
            out.push({
                "id": "like",
                "label": MusicLists.isLiked(m.path) ? "Unlike" : "Like"
            });
        if (canOpen(m))
            out.push({
                "id": "open",
                "label": "Open"
            });
        return out;
    }

    function playLabelOf(m: var): string {
        if (picking)
            return "Add here";
        if (m !== null && m.kind === "new")
            return "Create";
        if (m !== null && m.kind === "recent")
            return "Search";
        return "Play";
    }

    function has(id: string): bool {
        return offers().some(o => o.id === id);
    }

    // What a row stands for, as entries the player can queue
    function entriesOf(m: var): var {
        if (m === null)
            return [];
        if (onAlbums)
            return m.tracks;
        if (!m.path)
            return [];
        return [Music.lookup(m.path) || MusicLists.entry(m)];
    }
}
