pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland

// The clipboard's memory. No visuals: the clipboard panel draws, this keeps the history,
// runs cliphist and wl-copy, and remembers the extras. It lives outside the panel so the
// history is already loaded when the panel opens, and so copies are noticed while it is
// closed (start() is called when the shell starts).
//
// The history itself is cliphist's (stored by `wl-paste --watch cliphist store`, started
// with the session). On top of it this adds:
//   - when and from which app each thing was copied (a watcher notes each new entry)
//   - pins: text kept for good, outside the history's size limit
//   - private mode: while on, new copies are dropped from the history again
//   - one-key transforms (clean a link, one line, a colour as rgb or hsl, ...)
//   - paste straight into the window you came from, and copy several as one
//   - the right type for a copied image, and thumbnails for the newest ones
//
// Needs cliphist and wl-clipboard; pasting needs `wtype` (it says so if it is missing).
// What an entry is, and the text changes, are in ClipText.qml.
Singleton {
    id: store

    // How much of an entry the panel loads to show (bytes)
    readonly property int textBytes: 24000
    // How many of the newest images get a thumbnail made when the list loads
    readonly property int thumbMax: 24
    readonly property string thumbDir: (Quickshell.env("XDG_RUNTIME_DIR") || "/tmp") + "/qs-clip"
    readonly property string stateDir: (Quickshell.env("XDG_STATE_HOME") || Config.home + "/.local/state") + "/quickshell"
    property bool loaded: false
    property var rawLines: []
    property var entries: []
    property var pinEntries: []
    property var counts: ({
            "all": 0,
            "text": 0,
            "link": 0,
            "image": 0,
            "pinned": 0
        })
    property var pins: []
    property var meta: ({})
    property var known: ({})
    property var thumbs: ({})
    property var textCache: ({})
    property var decodeQueue: []
    property var imageQueue: []
    // Private mode: new copies are removed from the history again
    property bool paused: false
    // A short message for the panel ("Pinned", "Removed"), and whether it is an error
    property string note: ""
    property bool noteIsError: false
    // The window you were in when the panel opened (paste goes back there)
    property string prevApp: ""
    property int newestTries: 0

    function start(): bool {
        scan();
        return true;
    }

    function say(text: string, isError: bool): void {
        note = text;
        noteIsError = !!isError;
        noteTimer.restart();
    }

    function curClass(): string {
        const t = Hyprland.activeToplevel;
        const o = t ? t.lastIpcObject : null;
        return o && o.class ? String(o.class) : "";
    }

    // ---- Building the list --------------------------------------------------
    function makeEntry(line) {
        const m = /^(\d+)\s+([\s\S]*)$/.exec(line);
        if (!m)
            return null;
        const preview = m[2];
        const binary = /^\[\[ binary data/.test(preview);
        const im = binary ? ClipText.imageMeta(preview) : ["", "", ""];
        const mt = meta[m[1]];
        return {
            "id": m[1],
            "raw": line,
            "preview": preview,
            "binary": binary,
            "kind": ClipText.kindOf(preview, binary),
            "t": mt ? mt.t : 0,
            "app": mt ? mt.app : "",
            "imgFmt": im[0],
            "imgSize": im[1],
            "imgDims": im[2],
            "pid": ""
        };
    }

    function makePinEntry(p) {
        return {
            "id": "p:" + p.pid,
            "raw": "",
            "preview": ClipText.oneLine(p.text).slice(0, 400),
            "text": p.text,
            "binary": false,
            "kind": ClipText.kindOf(p.text, false),
            "t": p.at,
            "app": "Pinned",
            "imgFmt": "",
            "imgSize": "",
            "imgDims": "",
            "pid": p.pid
        };
    }

    // The pins that stand for an entry: the pin made from this very entry, or one with the same
    // text (copying a pinned text again gives it a new id, so the id alone loses track of it).
    // Pinning is kept out of the entries on purpose: when a pin changes, the history list must
    // not be rebuilt, or it jumps back to the top.
    function pinsOf(e): var {
        if (!e)
            return [];
        if (e.pid !== "")
            return [e.pid];
        return pins.filter(p => p.src === e.id || (!e.binary && ClipText.oneLine(p.text).slice(0, 400) === e.preview)).map(p => p.pid);
    }

    function isPinned(e): bool {
        return pinsOf(e).length > 0;
    }

    // After the pins changed: the Pinned list and its count, and the file. The history stays as it is.
    function commitPins(): void {
        pinEntries = pins.map(makePinEntry);
        const c = Object.assign({}, counts);
        c.pinned = pins.length;
        counts = c;
        saveState();
    }

    function rebuild(): void {
        const list = rawLines.map(l => makeEntry(l)).filter(e => e !== null);
        entries = list;
        pinEntries = pins.map(makePinEntry);
        counts = {
            "all": list.length,
            "text": list.filter(e => e.kind !== "image" && e.kind !== "link").length,
            "link": list.filter(e => e.kind === "link").length,
            "image": list.filter(e => e.kind === "image").length,
            "pinned": pins.length
        };
    }

    function scan(): void {
        if (!scanner.running)
            scanner.running = true;
    }

    function onScanned(text: string): void {
        const lines = text.split("\n").filter(l => l.trim().length > 0);
        rawLines = lines;
        const k = {};
        lines.forEach(l => {
            const m = /^(\d+)\s/.exec(l);
            if (m)
                k[m[1]] = true;
        });
        known = k;
        // Notes about entries that are gone are dropped
        let changed = false;
        Object.keys(meta).forEach(id => {
            if (!k[id]) {
                delete meta[id];
                changed = true;
            }
        });
        if (changed)
            saveTimer.start();
        loaded = true;
        rebuild();
        makeThumbs();
    }

    function makeThumbs(): void {
        if (thumbProc.running || !entries.some(e => e.kind === "image" && thumbs[e.id] === undefined))
            return;
        thumbProc.command = ["bash", Quickshell.shellPath("services/clip-thumbs.sh"), thumbDir, String(thumbMax)];
        thumbProc.running = true;
    }

    function thumbUrl(e): string {
        const p = e ? thumbs[e.id] : "";
        return p ? "file://" + p : "";
    }

    // ---- Loading one entry to show it ---------------------------------------
    function ensureText(e): void {
        if (!e || e.binary || e.pid !== "" || textCache[e.id] !== undefined)
            return;
        if (decodeQueue.indexOf(e.id) < 0)
            decodeQueue = decodeQueue.concat([e.id]);
        pumpDecode();
    }

    function pumpDecode(): void {
        if (decodeProc.running || decodeQueue.length === 0)
            return;
        decodeProc.pendingId = decodeQueue[decodeQueue.length - 1];
        decodeQueue = decodeQueue.slice(0, -1);
        decodeProc.command = ["bash", "-c", "cliphist decode \"$1\" | head -c \"$2\"", "_", decodeProc.pendingId, String(textBytes)];
        decodeProc.running = true;
    }

    function cachePut(id: string, text: string): void {
        const c = Object.assign({}, textCache);
        c[id] = text;
        const ks = Object.keys(c);
        if (ks.length > 40)
            delete c[ks[0]];
        textCache = c;
    }

    // The whole text of an entry, or "" while it is still loading
    function textOf(e): string {
        if (!e || e.binary)
            return "";
        if (e.pid !== "")
            return e.text;
        const c = textCache[e.id];
        return c !== undefined ? c : "";
    }

    // The full-size picture of an image entry (the thumbnail is the same file)
    function ensureImage(e): void {
        if (!e || !e.binary || thumbs[e.id] !== undefined)
            return;
        if (imageQueue.indexOf(e.id) < 0)
            imageQueue = imageQueue.concat([e.id]);
        pumpImage();
    }

    function pumpImage(): void {
        if (imageProc.running || imageQueue.length === 0)
            return;
        imageProc.pendingId = imageQueue[imageQueue.length - 1];
        imageQueue = imageQueue.slice(0, -1);
        imageProc.command = ["bash", "-c", "umask 077; mkdir -p \"$1\"; cliphist decode \"$2\" > \"$1/$2.img\" && printf '%s' \"$1/$2.img\"", "_", thumbDir, imageProc.pendingId];
        imageProc.running = true;
    }

    // ---- Removing -----------------------------------------------------------
    function deleteEntries(list): void {
        const hist = list.filter(e => e.pid === "");
        const pinned = list.filter(e => e.pid !== "").map(e => e.pid);
        if (hist.length > 0) {
            Quickshell.execDetached(["bash", "-c", "d=$1; shift; for l in \"$@\"; do printf '%s\\n' \"$l\" | cliphist delete; id=${l%%[[:space:]]*}; rm -f -- \"$d/$id.img\"; done", "_", thumbDir].concat(hist.map(e => e.raw)));
            const gone = {};
            hist.forEach(e => gone[e.id] = true);
            rawLines = rawLines.filter(l => !gone[(/^(\d+)\s/.exec(l) || ["", ""])[1]]);
        }
        if (pinned.length > 0) {
            pins = pins.filter(p => pinned.indexOf(p.pid) < 0);
            saveTimer.restart();
        }
        rebuild();
        say(list.length === 1 ? "Removed" : "Removed " + list.length + " entries", false);
    }

    // The history goes; pins stay
    function wipe(): void {
        Quickshell.execDetached(["bash", "-c", "cliphist wipe; rm -rf -- \"$1\"", "_", thumbDir]);
        rawLines = [];
        thumbs = {};
        textCache = {};
        rebuild();
        say("History cleared  ·  pins kept", false);
    }

    // Save the pins and notes a little later (several changes become one write)
    function scheduleSave(): void {
        saveTimer.restart();
    }

    // ---- Private mode -------------------------------------------------------
    function setPaused(on: bool): void {
        if (on === paused)
            return;
        paused = on;
        say(on ? "Private  ·  new copies are not kept" : "Private mode off", false);
    }

    // ---- Noticing new copies ------------------------------------------------
    // A change on the clipboard: a moment later, look at the newest entry
    function onCopied(): void {
        if (!loaded) {
            scan();
            return;
        }
        newestTries = 2;
        afterCopy.interval = 350;
        afterCopy.restart();
    }

    function onNewest(line: string): void {
        const m = /^(\d+)\s/.exec(line);
        if (!m)
            return;
        const id = m[1];
        if (known[id]) {
            if (newestTries > 0) {
                newestTries--;
                afterCopy.interval = 1200;
                afterCopy.restart();
            }
            return;
        }
        newestTries = 0;
        known[id] = true;
        if (paused) {
            Quickshell.execDetached(["bash", "-c", "printf '%s\\n' \"$1\" | cliphist delete", "_", line]);
            return;
        }
        meta[id] = {
            "t": Math.floor(Date.now() / 1000),
            "app": ClipText.appLabel(curClass())
        };
        saveTimer.restart();
        scan();
    }

    function saveState(): void {
        stateFile.setText(JSON.stringify({
            "pins": pins,
            "meta": meta
        }));
    }

    Component.onCompleted: {
        Quickshell.execDetached(["mkdir", "-p", stateDir]);
        start();
    }

    // Paste goes back to the window you were in: note it the moment the panel is asked for
    Connections {
        target: SurfaceState

        function onCurrentChanged(): void {
            if (SurfaceState.current === "clipboard") {
                store.prevApp = store.curClass();
                store.scan();
            }
        }
    }

    FileView {
        id: stateFile

        path: store.stateDir + "/clipboard.json"
        printErrors: false
        onLoaded: {
            try {
                const d = JSON.parse(text());
                if (Array.isArray(d.pins))
                    store.pins = d.pins.filter(p => typeof p.text === "string" && typeof p.pid === "string");
                if (d.meta && typeof d.meta === "object")
                    store.meta = d.meta;
                store.rebuild();
            } catch (e) {}
        }
    }

    Process {
        id: scanner

        command: ["sh", "-c", "cliphist -preview-width 400 list 2>/dev/null || cliphist list"]
        stdout: StdioCollector {
            onStreamFinished: store.onScanned(text)
        }
    }

    Process {
        id: thumbProc

        stdout: StdioCollector {
            onStreamFinished: {
                const map = Object.assign({}, store.thumbs);
                // The script prints the id of every image that is ready
                text.split("\n").forEach(l => {
                    const id = l.trim();
                    if (/^\d+$/.test(id))
                        map[id] = store.thumbDir + "/" + id + ".img";
                });
                store.thumbs = map;
            }
        }
    }

    Process {
        id: decodeProc

        property string pendingId: ""

        stdout: StdioCollector {
            onStreamFinished: store.cachePut(decodeProc.pendingId, text)
        }
        onExited: store.pumpDecode()
    }

    Process {
        id: imageProc

        property string pendingId: ""

        stdout: StdioCollector {
            onStreamFinished: {
                if (text.trim() !== "") {
                    const map = Object.assign({}, store.thumbs);
                    map[imageProc.pendingId] = text.trim();
                    store.thumbs = map;
                }
            }
        }
        onExited: store.pumpImage()
    }

    // wl-paste runs the command each time the clipboard changes
    Process {
        command: ["wl-paste", "--type", "text", "--watch", "echo", "t"]
        running: true
        stdout: SplitParser {
            onRead: store.onCopied()
        }
    }

    Process {
        command: ["wl-paste", "--type", "image", "--watch", "echo", "i"]
        running: true
        stdout: SplitParser {
            onRead: store.onCopied()
        }
    }

    Process {
        id: newestProc

        command: ["sh", "-c", "cliphist -preview-width 400 list 2>/dev/null | head -n 1"]
        stdout: StdioCollector {
            onStreamFinished: store.onNewest(text.split("\n")[0])
        }
    }

    // A moment after a copy, once cliphist has stored it
    Timer {
        id: afterCopy

        interval: 350
        onTriggered: {
            if (!newestProc.running)
                newestProc.running = true;
        }
    }

    Timer {
        id: saveTimer

        interval: 3000
        onTriggered: store.saveState()
    }

    Timer {
        id: noteTimer

        interval: 3500
        onTriggered: store.note = ""
    }
}
