pragma Singleton
import QtQuick
import Quickshell

// The torrent file picker. A torrent or magnet link added from the panel starts paused (a magnet
// also pauses after fetching its metadata), and once its file list is known the panel offers it
// for choosing: tick the files you want, Enter. A torrent with a single file just starts.
// Config.downloadTorrentPick turns all of this off.

Singleton {
    id: tp

    property bool open: false
    property string gid: ""
    property string name: ""
    // [{index, name, length, on}]
    property var files: []
    property int cur: 0
    // Did the picker pause a running torrent (so Esc lets it go on)?
    property bool wePaused: false
    // Torrents waiting for their turn to be chosen: [{gid, name}]
    property var queue: []
    property var asked: ({})
    property double lastAdd: 0
    // Torrents waiting for you: nothing but your choice starts them
    property var awaiting: ({})

    readonly property int pageRows: 9
    readonly property int first: Math.max(0, Math.min(files.length - pageRows, cur - 4))
    readonly property int count: files.filter(f => f.on).length
    readonly property real bytes: files.reduce((a, f) => a + (f.on ? f.length : 0), 0)
    readonly property real total: files.reduce((a, f) => a + f.length, 0)

    // Options for a .torrent file: added paused, so its files can be chosen
    function pickOpts(o: var): var {
        if (Config.downloadTorrentPick) {
            o["pause"] = "true";
            lastAdd = Date.now();
        }
        return o;
    }

    // Options for a magnet link or a metalink: paused once the metadata is in
    function metaOpts(url: string, o: var): var {
        const e = Aria2.extOf(url);
        if (Config.downloadTorrentPick && (/^magnet:/i.test(url) || e === "torrent" || e === "metalink" || e === "meta4")) {
            o["pause-metadata"] = "true";
            lastAdd = Date.now();
        }
        return o;
    }

    // Looks at aria2's waiting list (raw statuses): any paused torrent that has done nothing yet,
    // after one was added in the last quarter hour, is for choosing. Also forgets what is gone.
    function scan(waiting: var): void {
        Object.keys(awaiting).forEach(function (g) {
            if (!Downloads.rowMap[g])
                delete awaiting[g];
        });
        if (!Config.downloadTorrentPick || Date.now() - lastAdd > 900000)
            return;
        waiting.forEach(function (d) {
            if (d.status !== "paused" || !d.infoHash || Number(d.completedLength || 0) > 0 || asked[d.gid])
                return;
            asked[d.gid] = true;
            Downloads.call("aria2.tellStatus", [d.gid, ["files", "bittorrent", "infoHash", "dir"]], function (res) {
                const st = res.result;
                // The stub of a magnet link that is still looking for its metadata
                if (!st || !st.files || st.files.length === 0 || /^\[METADATA\]/.test(st.files[0].path || ""))
                    return;
                if (st.files.length === 1) {
                    // Nothing to choose; the schedule may still want it to wait
                    if (!DownloadSchedule.holdNew)
                        Downloads.call("aria2.unpause", [d.gid], function () {
                            Downloads.refresh();
                        });
                    return;
                }
                delete DownloadSchedule.held[d.gid];
                awaiting[d.gid] = true;
                const nm = Aria2.defang(Aria2.nameOf(st));
                queue = queue.concat([
                    {
                        "gid": d.gid,
                        "name": nm
                    }
                ]);
                if (Downloads.isOpen)
                    next();
                else
                    Downloads.notify("Torrent ready", nm + "\n" + st.files.length + " files to choose from", false);
            });
        });
    }

    // The next torrent that was waiting for the panel to open
    function next(): void {
        if (open || queue.length === 0)
            return;
        const it = queue[0];
        queue = queue.slice(1);
        openFor(it.gid);
    }

    function openFor(id: string): void {
        if (!id) {
            Downloads.say("Choose a torrent first", true);
            return;
        }
        const r = Downloads.rowMap[id];
        if (r && (!r.isBt || r.metadata)) {
            Downloads.say("Only a torrent has files to choose", true);
            return;
        }
        Downloads.call("aria2.tellStatus", [id, ["files", "bittorrent", "infoHash", "status", "dir"]], function (res) {
            const st = res.result;
            // The panel was put away meanwhile: it is offered again when it opens
            if (!Downloads.isOpen) {
                queue = [
                    {
                        "gid": id,
                        "name": ""
                    }
                ].concat(queue);
                return;
            }
            if (!st || !st.files || st.files.length === 0 || /^\[METADATA\]/.test(st.files[0].path || "")) {
                Downloads.say("No files to choose yet", true);
                return;
            }
            if (st.status === "complete" || st.status === "error" || st.status === "removed") {
                Downloads.say("A finished torrent can't be changed", true);
                return;
            }
            files = LinkParse.torrentFiles(st.files, st.dir);
            gid = id;
            name = Aria2.defang(Aria2.nameOf(st));
            cur = 0;
            wePaused = false;
            // Choosing changes what it will fetch: hold it while you do
            if (st.status === "active" || st.status === "waiting") {
                Downloads.call("aria2.forcePause", [id], function () {});
                wePaused = true;
            }
            awaiting[id] = true;
            open = true;
        });
    }

    function close(): void {
        open = false;
        files = [];
        if (Downloads.isOpen)
            next();
    }

    // Esc: leave it as it was (a torrent that was waiting for you stays paused)
    function cancel(): void {
        if (wePaused) {
            delete awaiting[gid];
            if (DownloadSchedule.holdNew)
                DownloadSchedule.held[gid] = true;
            else
                Downloads.call("aria2.unpause", [gid], function () {
                    Downloads.refresh();
                });
        }
        close();
    }

    function apply(): void {
        const on = files.filter(f => f.on).map(f => f.index);
        if (on.length === 0) {
            Downloads.say("Tick at least one file", true);
            return;
        }
        const id = gid;
        const n = files.length;
        Downloads.call("aria2.changeOption", [id, {
                "select-file": LinkParse.fileRanges(on)
            }], function (res) {
            if (res.error) {
                Downloads.say(res.error.message, true);
                return;
            }
            delete awaiting[id];
            if (DownloadSchedule.holdNew) {
                DownloadSchedule.held[id] = true;
                Downloads.say("Chosen  \u00b7  waits for " + Config.downloadSchedule.start, false);
            } else {
                Downloads.call("aria2.unpause", [id], function () {
                    Downloads.refresh();
                });
                Downloads.say(on.length === n ? "Downloading all " + n + " files" : "Downloading " + on.length + " of " + n + " files", false);
            }
        });
        close();
    }

    function toggle(i: int): void {
        files = files.map((f, k) => k === i ? Object.assign({}, f, {
                "on": !f.on
            }) : f);
    }

    function setAll(mode: string): void {
        files = files.map(f => Object.assign({}, f, {
                "on": mode === "all" ? true : (mode === "none" ? false : !f.on)
            }));
    }

    function move(d: int): void {
        cur = Math.max(0, Math.min(files.length - 1, cur + d));
    }

    // Keys while the picker is up: it takes every key
    function key(event: var): bool {
        if (!open)
            return false;
        const k = event.key;
        if (k === Qt.Key_Escape)
            cancel();
        else if (k === Qt.Key_Return || k === Qt.Key_Enter)
            apply();
        else if (k === Qt.Key_Space)
            toggle(cur);
        else if (k === Qt.Key_Down || k === Qt.Key_J)
            move(1);
        else if (k === Qt.Key_Up || k === Qt.Key_K)
            move(-1);
        else if (k === Qt.Key_PageDown)
            move(pageRows - 1);
        else if (k === Qt.Key_PageUp)
            move(-(pageRows - 1));
        else if (k === Qt.Key_A)
            setAll("all");
        else if (k === Qt.Key_N)
            setAll("none");
        else if (k === Qt.Key_I)
            setAll("flip");
        return true;
    }
}
