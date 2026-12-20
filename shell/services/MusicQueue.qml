pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// What plays next: handing a list of songs to mpv, editing the queue, and picking up where
// the last session stopped (the queue and the position are kept in the state folder).
// Reads and drives services/Music; nothing here draws.

Singleton {
    id: root

    // The play queue is written here and handed to mpv in one go
    readonly property string queueFile: Music.runtime + "/quickshell-music-queue.m3u"
    readonly property string stateFilePath: Config.stateDir + "/music-state.json"
    readonly property int queueCap: 2000

    property var nextList: null
    // What the last removal took out, for undo: { path, idx } or null
    property var lastRemoved: null
    // The last queue and position, read from disk: { queue, index, position, remote } or null
    property var saved: null
    property int resumeIdx: -1
    property string resumePath: ""
    property real resumeAt: 0
    readonly property bool resumable: saved !== null && Array.isArray(saved.queue) && saved.queue.length > 0 && !Music.hasTrack
    readonly property string resumeTitle: {
        if (!resumable)
            return "";
        const p = saved.queue[Math.min(saved.index || 0, saved.queue.length - 1)];
        const t = Music.lookup(p);
        return t ? t.title : Music.baseName(p);
    }

    // Play paths[start], then everything after it. The queue goes to mpv as one
    // playlist file (loadlist) rather than one command per track.
    function playList(paths: var, start: int): void {
        const list = paths.slice(start || 0, (start || 0) + queueCap);
        if (list.length === 0)
            return;
        Music.ensure();
        // A second request while the first is still being written replaces it
        if (writer.running)
            nextList = list;
        else
            writeList(list);
    }

    function writeList(list: var): void {
        writer.command = ["sh", "-c", "f=\"$1\"; shift; printf '%s\\n' \"$@\" > \"$f\"", "sh", queueFile].concat(list);
        writer.running = true;
    }

    // Entries are { path, title, artist, album, duration, cover }: files or URLs
    function playEntries(list: var, start: int): void {
        const l = list.slice(start || 0);
        Music.remember(l);
        playList(l.map(e => e.path), 0);
    }

    function enqueueEntries(list: var): void {
        Music.remember(list);
        list.forEach(e => Music.send(["loadfile", e.path, "append-play"]));
        Music.requestQueue();
    }

    function jumpTo(i: int): void {
        Music.send(["playlist-play-index", i]);
    }

    function currentIndex(): int {
        for (let i = 0; i < Music.queue.length; i++) {
            if (Music.queue[i].current)
                return i;
        }
        return -1;
    }

    // Put songs right after the one that plays, in order. With nothing playing they just
    // start. Returns true when they were put in the queue.
    function playNext(list: var): bool {
        if (list.length === 0)
            return false;
        Music.remember(list);
        const cur = currentIndex();
        if (!Music.online || Music.idle || cur < 0) {
            playList(list.map(e => e.path), 0);
            return false;
        }
        list.forEach((e, k) => Music.send(["loadfile", e.path, "insert-at", cur + 1 + k]));
        Music.requestQueue();
        return true;
    }

    // Move the entry at `from` to the place of the one at `to`. (mpv counts `to` before the
    // move: to take one step down, `to` is from + 2.)
    function move(from: int, to: int): void {
        Music.send(["playlist-move", from, to]);
        Music.requestQueue();
    }

    function remove(i: int): void {
        if (i >= 0 && i < Music.queue.length)
            lastRemoved = {
                "path": Music.queue[i].filename,
                "idx": i
            };
        Music.send(["playlist-remove", i]);
    }

    // Put the last removed entry back where it was
    function undoRemove(): bool {
        const r = lastRemoved;
        if (r === null)
            return false;
        lastRemoved = null;
        if (!Music.online || Music.idle || Music.queue.length === 0)
            Music.send(["loadfile", r.path, "append-play"]);
        else
            Music.send(["loadfile", r.path, "insert-at", Math.min(r.idx, Music.queue.length)]);
        Music.requestQueue();
        return true;
    }

    function clear(): void {
        Music.send(["playlist-clear"]);
    }

    // ---- Resume -----------------------------------------------------------
    function saveSoon(): void {
        if (Music.online && !Music.idle)
            saveTimer.restart();
    }

    function saveNow(): void {
        if (!Music.online || Music.idle || Music.path === "" || Music.queue.length === 0)
            return;
        const paths = Music.queue.map(e => e.filename);
        stateFile.setText(JSON.stringify({
            "queue": paths,
            "index": Math.max(0, currentIndex()),
            "position": Math.floor(Music.position),
            "remote": paths.filter(p => Music.remote[p]).map(p => Music.remote[p])
        }));
    }

    function restore(text: string): void {
        let d = null;
        try {
            d = JSON.parse(text);
        } catch (e) {
            d = null;
        }
        if (d === null || !Array.isArray(d.queue))
            return;
        Music.remember(d.remote || []);
        saved = d;
    }

    function resume(): void {
        if (!resumable)
            return;
        const list = saved.queue.slice(0, queueCap);
        resumeIdx = Math.max(0, Math.min(saved.index || 0, list.length - 1));
        resumePath = list[resumeIdx];
        resumeAt = saved.position || 0;
        Music.ensure();
        if (writer.running)
            nextList = list;
        else
            writeList(list);
    }

    function tryResumeSeek(): void {
        if (resumePath !== "" && Music.path === resumePath && Music.duration > 0) {
            const at = resumeAt;
            resumePath = "";
            resumeAt = 0;
            if (at > 2 && at < Music.duration - 2)
                Music.seekTo(at);
        }
    }

    Connections {
        target: Music

        function onPathChanged(): void {
            root.tryResumeSeek();
            root.saveSoon();
            root.warmNext();
        }

        function onDurationChanged(): void {
            root.tryResumeSeek();
        }

        function onQueueChanged(): void {
            root.saveSoon();
            root.warmNext();
        }
    }

    // ---- Getting the next online songs ready ------------------------------------
    // mpv asks yt-dlp where a stream is only when its song starts, which is seconds of silence
    // for every online song (mpv's own prefetch does not work for those). So while one plays,
    // the next few are asked for: music/ytdl-cache.sh keeps the answers and hands them to mpv
    // at once when it asks.
    readonly property int warmAhead: 2
    readonly property int warmKeepMs: 100 * 60000
    property var warmed: ({})
    property var warmQueue: []

    function warmNext(): void {
        const cur = currentIndex();
        if (!Music.hasTrack || cur < 0)
            return;
        const now = Date.now();
        for (let i = cur + 1; i <= cur + warmAhead && i < Music.queue.length; i++) {
            const url = Music.queue[i].filename;
            if (Music.isRemote(url) && !(warmed[url] > now - warmKeepMs) && warmQueue.indexOf(url) < 0)
                warmQueue = warmQueue.concat([url]);
        }
        pumpWarm();
    }

    // One at a time, so YouTube is not asked for everything together
    function pumpWarm(): void {
        if (warmProc.running || warmQueue.length === 0)
            return;
        const url = warmQueue[0];
        warmQueue = warmQueue.slice(1);
        warmProc.url = url;
        warmProc.command = ["sh", Music.ytdlWrapper, "--warm", url];
        warmProc.running = true;
        const w = Object.assign({}, warmed);
        w[url] = Date.now();
        warmed = w;
    }

    Process {
        id: warmProc

        property string url: ""

        onExited: code => {
            // It did not work: let the next change of song try again
            if (code !== 0) {
                const w = Object.assign({}, root.warmed);
                delete w[url];
                root.warmed = w;
            }
            root.pumpWarm();
        }
    }

    // Writes the queue file, then tells mpv to load it
    Process {
        id: writer

        onExited: code => {
            if (code === 0) {
                // Resuming: stay paused and go to the saved entry
                if (root.resumeIdx >= 0)
                    Music.send(["set_property", "pause", true]);
                Music.send(["loadlist", root.queueFile, "replace"]);
                if (root.resumeIdx >= 0) {
                    Music.send(["playlist-play-index", root.resumeIdx]);
                    root.resumeIdx = -1;
                } else {
                    if (Music.shuffle)
                        Music.send(["playlist-shuffle"]);
                    Music.send(["set_property", "pause", false]);
                }
            }
            if (root.nextList) {
                const l = root.nextList;
                root.nextList = null;
                root.writeList(l);
            }
        }
    }

    FileView {
        id: stateFile

        path: root.stateFilePath
        printErrors: false
        onLoaded: root.restore(text())
    }

    // A moment after the queue or the track changes, and every few seconds while playing
    Timer {
        id: saveTimer

        interval: 1500
        onTriggered: root.saveNow()
    }

    Timer {
        interval: 8000
        repeat: true
        running: Music.playing
        onTriggered: root.saveNow()
    }
}
