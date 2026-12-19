pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// The music player's backend: one resident mpv that plays ~/Music (and streams, later),
// driven over its JSON IPC socket. mpv is started detached, so the music keeps playing when
// the shell reloads, and the shell reattaches to it (same socket).
// The bar's media chip and the music surface both read from here; nothing here draws.
// The library is services/MusicLibrary, the queue and resume services/MusicQueue, the sleep
// timer services/MusicSleep.
// The lyrics are services/MusicLyrics.

Singleton {
    id: root

    readonly property string runtime: Quickshell.env("XDG_RUNTIME_DIR") || "/tmp"
    readonly property string sockPath: runtime + "/quickshell-music.sock"
    // --no-config: your normal mpv.conf (uosc, night mode, resume) is for video
    readonly property var mpvCommand: ["mpv", "--no-config", "--idle=yes", "--no-video", "--force-window=no", "--no-terminal", "--audio-display=no", "--load-scripts=no", "--load-unsafe-playlists=yes", "--keep-open=no", "--audio-client-name=quickshell-music", "--ytdl=yes", "--ytdl-format=ba[ext=m4a]/ba", "--prefetch-playlist=yes", "--gapless-audio=yes", "--cache=yes", "--demuxer-readahead-secs=30", "--volume=70", "--volume-max=130", "--input-ipc-server=" + sockPath]

    // Mirrored from mpv
    property bool online: false
    // mpv could not be started or never answered (not installed, say)
    property bool failed: false
    property bool idle: true
    property bool paused: true
    property string path: ""
    property string title: ""
    property string artist: ""
    property string album: ""
    property real position: 0
    property real duration: 0
    property int volume: 70
    property bool muted: false
    property bool shuffle: false
    // off | all | one
    property string repeat: "off"
    // [{ filename, current }]
    property var queue: []
    // file:// or https:// url of the cover art, or ""
    property string cover: ""

    readonly property bool hasTrack: online && !idle && path !== ""
    readonly property bool playing: hasTrack && !paused
    // 0..1
    readonly property real progress: duration > 0 ? Math.min(1, position / duration) : 0

    // The song could not be played: mpv's words, and whether it was a stream
    signal playbackFailed(string message, bool remote)

    property var pending: []
    property bool launched: false
    property int attempts: 0
    property bool loopAll: false
    property bool loopOne: false
    property string coverFor: ""
    property bool coverDirty: false
    property double lastFailAt: 0
    // Streamed tracks: url -> { path, title, artist, album, duration, cover }
    property var remote: ({})
    // "Daft Punk/Discovery/01 One More Time.mp3" -> "01 One More Time"
    function baseName(p: string): string {
        const f = p.split("/").pop();
        const i = f.lastIndexOf(".");
        return i > 0 ? f.slice(0, i) : f;
    }

    function isRemote(p: string): bool {
        return /^https?:\/\//.test(p || "");
    }

    // Tell the player what a URL is before it is queued
    function remember(list: var): void {
        const m = Object.assign({}, remote);
        let any = false;
        for (const e of list) {
            if (e && isRemote(e.path)) {
                m[e.path] = {
                    "path": e.path,
                    "title": e.title || "",
                    "artist": e.artist || "",
                    "album": e.album || "",
                    "duration": e.duration || 0,
                    "cover": e.cover || ""
                };
                any = true;
            }
        }
        if (any)
            remote = m;
    }

    function lookup(p: string): var {
        return MusicLibrary.byPath[p] || remote[p] || null;
    }

    function fmt(sec: real): string {
        if (!isFinite(sec) || sec < 0)
            return "0:00";
        const s = Math.floor(sec);
        const m = Math.floor(s / 60);
        const pad = n => (n < 10 ? "0" : "") + n;
        return m >= 60 ? Math.floor(m / 60) + ":" + pad(m % 60) + ":" + pad(s % 60) : m + ":" + pad(s % 60);
    }

    // ---- Talking to mpv -------------------------------------------------
    function writeRaw(obj: var): void {
        sock.write(JSON.stringify(obj) + "\n");
    }

    function send(cmd: var): void {
        if (!online) {
            pending.push(cmd);
            ensure();
            return;
        }
        writeRaw({
            "command": cmd
        });
        sock.flush();
    }

    // Connect to mpv, starting it if nothing is listening
    function ensure(): void {
        if (online)
            return;
        // The last try never got an answer: whatever was started is stuck or gone, so clear it
        // away and start a new one, instead of waiting again for an mpv that is not coming
        if (failed) {
            launched = false;
            Quickshell.execDetached(["pkill", "-f", "--", "--input-ipc-server=" + sockPath]);
        }
        attempts = 0;
        failed = false;
        connectTimer.restart();
    }

    function requestQueue(): void {
        if (!online)
            return;
        writeRaw({
            "command": ["get_property", "playlist"],
            "request_id": 100
        });
        sock.flush();
    }

    function observe(): void {
        const props = ["pause", "idle-active", "time-pos", "duration", "volume", "mute", "path", "metadata", "playlist-pos", "playlist-count", "loop-playlist", "loop-file"];
        props.forEach((p, i) => writeRaw({
                "command": ["observe_property", i + 1, p]
            }));
        sock.flush();
    }

    function onLine(line: string): void {
        let m;
        try {
            m = JSON.parse(line);
        } catch (e) {
            return;
        }
        if (m.request_id === 100 && Array.isArray(m.data)) {
            queue = m.data.map(e => ({
                        "filename": e.filename,
                        "current": e.current === true
                    }));
        } else if (m.event === "end-file") {
            // A song that would not play: say so once, not for every entry of a bad run
            if (m.reason === "error" && Date.now() - lastFailAt > 2500) {
                lastFailAt = Date.now();
                playbackFailed(m.file_error || "loading failed", isRemote(path));
            }
        } else if (m.event === "property-change") {
            onProperty(m.name, m.data);
        }
    }

    function onProperty(name: string, d: var): void {
        switch (name) {
        case "pause":
            paused = d === true;
            break;
        case "idle-active":
            idle = d === true;
            break;
        case "time-pos":
            {
                // mpv reports this many times a second; a fifth of a second is finer than
                // anything on screen shows (a jump or a reset to 0 always passes)
                const p = typeof d === "number" ? d : 0;
                if (p === 0 || Math.abs(p - position) >= 0.2)
                    position = p;
                break;
            }
        case "duration":
            duration = typeof d === "number" ? d : 0;
            break;
        case "volume":
            volume = typeof d === "number" ? Math.round(d) : volume;
            break;
        case "mute":
            muted = d === true;
            break;
        case "loop-playlist":
        case "loop-file":
            applyRepeat(name, d);
            break;
        case "path":
            onPath(typeof d === "string" ? d : "");
            break;
        case "metadata":
            applyMeta(d);
            break;
        case "playlist-pos":
        case "playlist-count":
            requestQueue();
            break;
        }
    }

    function onPath(p: string): void {
        path = p;
        if (p === "") {
            title = "";
            artist = "";
            album = "";
            cover = "";
        } else if (remote[p]) {
            title = remote[p].title;
            artist = remote[p].artist;
            album = remote[p].album;
            cover = remote[p].cover;
        } else if (isRemote(p)) {
            title = p;
            artist = "";
            album = "";
            cover = "";
        } else {
            // Until the tags arrive, show the file name, and nothing of the song before it
            title = baseName(p);
            artist = "";
            album = "";
            cover = "";
            fetchCover();
        }
        requestQueue();
    }

    function applyRepeat(name: string, d: var): void {
        const on = d === "inf" || d === true || (typeof d === "number" && d > 0);
        if (name === "loop-playlist")
            loopAll = on;
        else
            loopOne = on;
        repeat = loopOne ? "one" : (loopAll ? "all" : "off");
    }

    // mpv hands tags over with whatever case the file used
    function applyMeta(d: var): void {
        if (!d || typeof d !== "object" || remote[path])
            return;
        const m = {};
        for (const k of Object.keys(d))
            m[k.toLowerCase()] = d[k];
        if (m.title)
            title = m.title;
        artist = m.artist || m.album_artist || "";
        album = m.album || "";
    }

    function fetchCover(): void {
        if (isRemote(path))
            return;
        if (coverProc.running) {
            coverDirty = true;
            return;
        }
        coverFor = path;
        coverProc.running = true;
    }

    // ---- Controls -------------------------------------------------------
    function playPause(): void {
        if (hasTrack)
            send(["cycle", "pause"]);
    }

    function next(): void {
        send(["playlist-next"]);
    }

    // Restart the track if it has been playing a while, like most players
    function prev(): void {
        if (position > 3)
            send(["seek", 0, "absolute"]);
        else
            send(["playlist-prev"]);
    }

    function stop(): void {
        send(["stop"]);
    }

    function seekTo(sec: real): void {
        send(["seek", Math.max(0, sec), "absolute"]);
    }

    function seekBy(sec: real): void {
        send(["seek", sec, "relative"]);
    }

    function setVolume(v: real): void {
        send(["set_property", "volume", Math.max(0, Math.min(130, Math.round(v)))]);
    }

    // One wheel notch or key press: five points
    function nudge(delta: real): void {
        send(["add", "volume", delta > 0 ? 5 : -5]);
    }

    function toggleMute(): void {
        send(["cycle", "mute"]);
    }

    function toggleShuffle(): void {
        shuffle = !shuffle;
        send([shuffle ? "playlist-shuffle" : "playlist-unshuffle"]);
    }

    function cycleRepeat(): void {
        const to = repeat === "off" ? "all" : (repeat === "all" ? "one" : "off");
        send(["set_property", "loop-playlist", to === "all" ? "inf" : "no"]);
        send(["set_property", "loop-file", to === "one" ? "inf" : "no"]);
    }

    // ---- Plumbing -------------------------------------------------------
    // Attach to a running mpv at once, quietly; mpv is only started by ensure()
    Component.onCompleted: {
        sock.connected = true;
        Quickshell.execDetached(["mkdir", "-p", Config.stateDir]);
    }

    Socket {
        id: sock

        path: root.sockPath
        connected: false
        parser: SplitParser {
            onRead: line => root.onLine(line)
        }
        onConnectedChanged: {
            if (connected) {
                root.online = true;
                root.failed = false;
                root.observe();
                root.requestQueue();
                const p = root.pending;
                root.pending = [];
                p.forEach(c => root.send(c));
            } else if (root.online) {
                // mpv went away
                root.online = false;
                root.launched = false;
                root.idle = true;
                root.paused = true;
                root.path = "";
                root.title = "";
                root.artist = "";
                root.position = 0;
                root.duration = 0;
                root.queue = [];
            }
        }
    }

    // Try the socket; if nobody answers after a moment, start mpv
    Timer {
        id: connectTimer

        interval: 400
        repeat: true
        onTriggered: {
            if (root.online) {
                stop();
                return;
            }
            root.attempts++;
            if (root.attempts === 2 && !root.launched) {
                root.launched = true;
                Quickshell.execDetached(root.mpvCommand);
            }
            sock.connected = false;
            sock.connected = true;
            if (root.attempts > 25) {
                root.failed = true;
                console.warn("Music: mpv did not answer on " + root.sockPath + ". Try it by hand: " + root.mpvCommand.join(" "));
                stop();
            }
        }
    }

    // Looks for an mpv that started without us, and again when it goes away
    Timer {
        interval: 2500
        running: !root.online && !connectTimer.running
        repeat: true
        onTriggered: {
            sock.connected = false;
            sock.connected = true;
        }
    }

    Process {
        id: coverProc

        command: ["bash", Quickshell.shellPath("music/cover.sh"), root.coverFor]
        stdout: StdioCollector {
            onStreamFinished: {
                const p = text.trim();
                if (root.coverFor === root.path)
                    root.cover = p !== "" ? "file://" + p : "";
                if (root.coverDirty || root.coverFor !== root.path) {
                    root.coverDirty = false;
                    if (root.path !== "")
                        root.fetchCover();
                }
            }
        }
    }
}
