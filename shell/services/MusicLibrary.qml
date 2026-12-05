pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// The files in ~/Music, read by music/scan.sh (tags through ffprobe, cached by path, size
// and time, so every scan after the first is nearly instant). Holds the sorted track list,
// the same tracks grouped into albums, and a path lookup. No playback: see services/Music.

Singleton {
    id: root

    // [{ path, artist, album, title, track, key }], sorted by artist, album, track number
    property var tracks: []
    // [{ key, album, artist, count, tracks }], in the same order
    property var albums: []
    // path -> track
    property var byPath: ({})
    property bool scanning: false
    property bool scanned: false

    property var buffer: []

    function scan(): void {
        if (scanning)
            return;
        scanning = true;
        buffer = [];
        proc.running = true;
    }

    function lookup(path: string): var {
        return byPath[path] || null;
    }

    // Artist, album, then track number (files without tags sort last, by path)
    function sortKey(t: var): string {
        return (t.artist || "\uffff").toLowerCase() + "\u0000" + (t.album || "\uffff").toLowerCase() + "\u0000" + String(t.track).padStart(4, "0") + "\u0000" + t.path.toLowerCase();
    }

    function finish(): void {
        const list = buffer;
        buffer = [];
        const keyed = list.map(t => ({
                    "t": t,
                    "k": sortKey(t)
                }));
        keyed.sort((a, b) => a.k < b.k ? -1 : (a.k > b.k ? 1 : 0));
        const sorted = keyed.map(x => x.t);
        const map = {};
        const groups = {};
        const grouped = [];
        for (const t of sorted) {
            t.key = t.artist + "|" + t.album;
            map[t.path] = t;
            let g = groups[t.key];
            if (!g) {
                g = {
                    "key": t.key,
                    "album": t.album || "Unsorted",
                    "artist": t.artist,
                    "count": 0,
                    "tracks": []
                };
                groups[t.key] = g;
                grouped.push(g);
            }
            g.tracks.push(t);
            g.count++;
        }
        byPath = map;
        tracks = sorted;
        albums = grouped;
        scanning = false;
        scanned = true;
    }

    Process {
        id: proc

        command: ["bash", Quickshell.shellPath("music/scan.sh"), Config.musicDir]
        stdout: SplitParser {
            onRead: line => {
                const f = line.split("\t");
                if (f.length >= 5)
                    root.buffer.push({
                        "path": f[0],
                        "artist": f[1],
                        "album": f[2],
                        "title": f[3],
                        "track": parseInt(f[4]) || 0
                    });
            }
        }
        onExited: root.finish()
    }
}
