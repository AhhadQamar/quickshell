pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Playlists of the music player: plain .m3u8 files in ~/Music/Playlists that any other
// player can open. "Liked Songs" is one of them. The files are read and written by
// music/lists.py, one request at a time, in order.

Singleton {
    id: root

    readonly property string dir: Config.musicDir + "/Playlists"
    readonly property string likedName: "Liked Songs"

    // [{ name, count }], Liked Songs first
    property var lists: []
    // path or URL -> true, for the hearts
    property var liked: ({})

    // A list was changed on disk (name)
    signal written(string name)
    // The songs of a list: the tag you asked with, the list's name, and
    // [{ path, title, artist, album, duration, cover }]
    signal fetched(int tag, string name, var entries)

    property var ops: []
    property var cur: null
    property var buf: []

    function isLiked(p: string): bool {
        return liked[p] === true;
    }

    // Any track-like thing as what a playlist file keeps
    function entry(t: var): var {
        return {
            "path": t.path,
            "title": t.title || "",
            "artist": t.artist || "",
            "album": t.album || "",
            "duration": t.duration || 0,
            "cover": t.cover || ""
        };
    }

    // What plays now, or null
    function playingEntry(): var {
        if (!Music.hasTrack)
            return null;
        const t = Music.lookup(Music.path);
        return {
            "path": Music.path,
            "title": Music.title || (t ? t.title : ""),
            "artist": Music.artist || (t ? t.artist : ""),
            "album": Music.album || (t ? t.album : ""),
            "duration": Music.duration || 0,
            "cover": Music.isRemote(Music.path) ? Music.cover : ""
        };
    }

    function run(kind: string, args: var, extra: var): void {
        ops.push(Object.assign({
            "kind": kind,
            "args": args
        }, extra || {}));
        pump();
    }

    function pump(): void {
        if (proc.running || ops.length === 0)
            return;
        cur = ops.shift();
        buf = [];
        proc.command = ["qs-music-py", Quickshell.shellPath("music/lists.py"), dir].concat(cur.args);
        proc.running = true;
    }

    function refresh(): void {
        run("list", ["list"]);
        run("liked", ["show", likedName]);
    }

    function fetch(name: string, tag: int): void {
        run("show", ["show", name], {
            "name": name,
            "tag": tag
        });
    }

    function add(name: string, entries: var): void {
        const clean = entries.filter(e => e && e.path);
        if (clean.length === 0)
            return;
        run("write", ["add", name, JSON.stringify(clean)], {
            "name": name
        });
    }

    function removeTrack(name: string, path: string): void {
        run("write", ["remove", name, path], {
            "name": name
        });
    }

    function create(name: string): void {
        run("write", ["create", name], {
            "name": name
        });
    }

    function del(name: string): void {
        run("write", ["delete", name], {
            "name": name
        });
    }

    // Heart on or off; returns the new state. The heart answers at once, the file follows.
    function toggleLike(e: var): bool {
        if (!e || !e.path)
            return false;
        const m = Object.assign({}, liked);
        const was = m[e.path] === true;
        if (was) {
            delete m[e.path];
            removeTrack(likedName, e.path);
        } else {
            m[e.path] = true;
            add(likedName, [e]);
        }
        liked = m;
        return !was;
    }

    function entryOf(f: var): var {
        return {
            "path": f[0],
            "title": f[1] || "",
            "artist": f[2] || "",
            "album": f[3] || "",
            "duration": parseInt(f[4]) || 0,
            "cover": f[5] || ""
        };
    }

    function onDone(): void {
        const c = cur;
        cur = null;
        if (c !== null) {
            const rows = buf.map(l => l.split("\t"));
            if (c.kind === "list") {
                lists = rows.filter(f => f[0] !== "").map(f => ({
                            "name": f[0],
                            "count": parseInt(f[1]) || 0
                        }));
            } else if (c.kind === "liked" || c.kind === "show") {
                const entries = rows.filter(f => f.length >= 2 && f[0] !== "").map(f => entryOf(f));
                if (c.kind === "liked") {
                    const m = {};
                    for (const e of entries)
                        m[e.path] = true;
                    liked = m;
                } else {
                    fetched(c.tag, c.name, entries);
                }
            } else if (c.kind === "write") {
                // Counts and, for Liked Songs, the hearts
                refresh();
                written(c.name);
            }
        }
        pump();
    }

    Component.onCompleted: refresh()

    Process {
        id: proc

        stdout: SplitParser {
            onRead: line => root.buf.push(line)
        }
        onExited: root.onDone()
    }
}
