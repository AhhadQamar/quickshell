pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import qs.core

// The lyrics of the song that plays: no UI in here. They are fetched by music/lyrics.py (a .lrc next to the
// file, then a cache, then LRCLIB) for the song that is playing, but only while the panel is showing them
// or the bar chip wants them (Config.musicBarLyrics). Synced lyrics have a time for every line; plain ones
// do not. Lyrics that run early or late can be moved a quarter of a second at a time; that is kept per song
// in ~/.local/state/quickshell/music-lyric-offsets.json. The panel is surfaces/music; the bar's line is
// bar/MediaChip.

Singleton {
    id: root

    // The panel is showing them (the music panel sets and clears this; it also clears itself when
    // some other surface takes over)
    property bool viewing: false
    // The bar chip asks for the panel to open on the lyrics
    property bool viewRequest: false
    readonly property bool wanted: viewing || (Config.musicBarLyrics && Music.hasTrack)

    // [{ t, text }]  (t is -1 when the lyrics are not synced)
    property var lines: []
    property bool synced: false
    // "" | loading | ok | none | error
    property string status: ""
    property string error: ""
    // The song the lyrics above belong to, and the one being asked about
    property string forPath: ""
    property string reqPath: ""
    property string buf: ""
    property bool again: false
    // Seconds the lines are moved earlier (+) or later (-)
    property real offset: 0
    property var offsets: ({})

    // The line being sung: the last one that has started (a touch early reads better)
    readonly property int index: {
        if (!synced || lines.length === 0)
            return -1;
        const t = Music.position + 0.2 + offset;
        let lo = 0;
        let hi = lines.length - 1;
        let r = -1;
        while (lo <= hi) {
            const m = (lo + hi) >> 1;
            if (lines[m].t <= t) {
                r = m;
                lo = m + 1;
            } else {
                hi = m - 1;
            }
        }
        return r;
    }

    // The words to show when there is nothing to sing
    readonly property string emptyText: !Music.hasTrack ? "Nothing playing" : (status === "error" ? error : (status === "none" ? "No lyrics found for this song" : "Looking for lyrics…"))

    onWantedChanged: ensure()
    Component.onCompleted: ensure()

    // Look for the lyrics of what is playing, unless they are here already
    function ensure(): void {
        if (!wanted || !Music.online || Music.path === "")
            return;
        if (forPath === Music.path && status !== "error")
            return;
        forPath = Music.path;
        status = "loading";
        lines = [];
        synced = false;
        error = "";
        offset = offsets[keyOf()] || 0;
        // The tags can still be arriving: give them a moment
        delay.restart();
    }

    // A song, as the offsets know it: the same song streamed or on disk is one
    function keyOf(): string {
        const t = Music.lookup(Music.path);
        const a = ((t && t.artist) || Music.artist || "").toLowerCase();
        const ti = ((t && t.title) || Music.title || "").toLowerCase();
        return a !== "" || ti !== "" ? a + "|" + ti : Music.path;
    }

    // Move the lines earlier (delta > 0) or later (delta < 0) for this song
    function nudge(delta: real): real {
        const v = Math.max(-10, Math.min(10, Math.round((offset + delta) * 100) / 100));
        offset = v;
        const m = Object.assign({}, offsets);
        if (v === 0)
            delete m[keyOf()];
        else
            m[keyOf()] = v;
        offsets = m;
        offsetFile.setText(JSON.stringify(m));
        return v;
    }

    function start(): void {
        if (!Music.online || Music.path === "" || forPath !== Music.path)
            return;
        if (proc.running) {
            again = true;
            return;
        }
        const t = Music.lookup(Music.path);
        const dur = Music.duration > 0 ? Music.duration : (t && t.duration ? t.duration : 0);
        reqPath = Music.path;
        buf = "";
        proc.command = ["qs-music-py", Quickshell.shellPath("music/lyrics.py"), Music.path, (t && t.artist) || Music.artist, (t && t.title) || Music.title, (t && t.album) || Music.album, String(Math.round(dur)), Config.musicLyricsSave ? "save" : "nosave"];
        proc.running = true;
    }

    function done(): void {
        // The song changed while this was running: ask about the new one
        if (again || reqPath !== Music.path) {
            again = false;
            if (forPath === Music.path)
                start();
            return;
        }
        let d = null;
        try {
            d = JSON.parse(buf);
        } catch (e) {
            d = null;
        }
        if (d === null || d.ok !== true) {
            status = "error";
            error = d && d.error ? d.error : "The lyrics lookup did not answer. Is python set up?";
            return;
        }
        if (d.none === true) {
            status = "none";
            return;
        }
        synced = d.synced === true;
        lines = d.lines.map(l => ({
                    "t": l[0],
                    "text": l[1]
                }));
        status = "ok";
    }

    // The song changed
    Connections {
        function onPathChanged(): void {
            root.ensure();
        }

        function onOnlineChanged(): void {
            root.ensure();
        }

        target: Music
    }

    // Another surface took over: the lyrics view is gone
    Connections {
        function onCurrentChanged(): void {
            if (SurfaceState.current !== "music")
                root.viewing = false;
        }

        target: SurfaceState
    }

    FileView {
        id: offsetFile

        path: Config.stateDir + "/music-lyric-offsets.json"
        printErrors: false
        onLoaded: {
            try {
                const d = JSON.parse(text());
                if (d && typeof d === "object") {
                    root.offsets = d;
                    if (root.forPath === Music.path)
                        root.offset = d[root.keyOf()] || 0;
                }
            } catch (e) {}
        }
    }

    Process {
        id: proc

        stdout: SplitParser {
            onRead: line => root.buf += line
        }
        onExited: root.done()
    }

    Timer {
        id: delay

        interval: 450
        onTriggered: root.start()
    }
}
