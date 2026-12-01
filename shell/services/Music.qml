pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// What the bar needs from the music player: the one resident mpv that the old
// shell starts, read over its JSON IPC socket. This service only attaches: it
// never starts mpv, so it can run beside the old shell and show what it plays.
// Starting mpv, the library, the queue, covers and lyrics come with the music
// surface (docs/IPC.md, target "music").

Singleton {
    id: root

    readonly property string sockPath: (Quickshell.env("XDG_RUNTIME_DIR") || "/tmp") + "/quickshell-music.sock"

    property bool online: false
    property bool idle: true
    property bool paused: true
    property string path: ""
    property string title: ""
    property string artist: ""
    property real position: 0
    property real duration: 0

    readonly property bool hasTrack: online && !idle && path !== ""
    readonly property bool playing: hasTrack && !paused
    // 0..1
    readonly property real progress: duration > 0 ? Math.min(1, position / duration) : 0

    function send(cmd: var): void {
        if (!online)
            return;
        sock.write(JSON.stringify({
            "command": cmd
        }) + "\n");
        sock.flush();
    }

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

    function nudge(delta: real): void {
        send(["add", "volume", delta > 0 ? 5 : -5]);
    }

    function observe(): void {
        const props = ["pause", "idle-active", "time-pos", "duration", "path", "media-title", "metadata"];
        props.forEach((p, i) => sock.write(JSON.stringify({
                "command": ["observe_property", i + 1, p]
            }) + "\n"));
        sock.flush();
    }

    function reset(): void {
        idle = true;
        paused = true;
        path = "";
        title = "";
        artist = "";
        position = 0;
        duration = 0;
    }

    function onLine(line: string): void {
        let m;
        try {
            m = JSON.parse(line);
        } catch (e) {
            return;
        }
        if (m.event !== "property-change")
            return;
        const d = m.data;
        switch (m.name) {
        case "pause":
            paused = d === true;
            break;
        case "idle-active":
            idle = d === true;
            break;
        case "time-pos":
            {
                // mpv reports this many times a second; a fifth of a second is
                // finer than the ruler shows (a jump or a reset always passes)
                const p = typeof d === "number" ? d : 0;
                if (p === 0 || Math.abs(p - position) >= 0.2)
                    position = p;
                break;
            }
        case "duration":
            duration = typeof d === "number" ? d : 0;
            break;
        case "path":
            path = typeof d === "string" ? d : "";
            if (path === "") {
                title = "";
                artist = "";
            }
            break;
        case "media-title":
            if (typeof d === "string")
                title = d;
            break;
        case "metadata":
            {
                // mpv hands tags over with whatever case the file used
                const tags = {};
                if (d && typeof d === "object") {
                    for (const k of Object.keys(d))
                        tags[k.toLowerCase()] = d[k];
                }
                artist = tags.artist || tags.album_artist || "";
                break;
            }
        }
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
                root.observe();
            } else if (root.online) {
                // mpv went away
                root.online = false;
                root.reset();
            }
        }
    }

    // Looks for mpv until it answers, and again whenever it goes away
    Timer {
        interval: 2500
        running: !root.online
        repeat: true
        triggeredOnStart: true
        onTriggered: {
            sock.connected = false;
            sock.connected = true;
        }
    }
}
