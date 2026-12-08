pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// The brain of the downloads panel: no UI in here. It reads aria2 (a user service, JSON-RPC on
// :6800), keeps the rows, the speed history and the counters, tells the bar's network disc
// (services/DownloadStatus) how things are going, and does what the panel asks (add, pause,
// resume, remove, retry, open). It lives outside the panel so downloads keep being watched, and
// finished ones announced, while the panel is closed.
//
// This pass is aria2 only: links, magnets and mirrors-free adds. Still to come from the old
// manager: yt-dlp video grabs, the torrent file picker, the schedule, the monthly usage cap,
// cURL / batch patterns and the leftovers cleanup.

Singleton {
    id: dl

    readonly property int historyLength: 80
    readonly property bool isOpen: SurfaceState.current === "downloads"
    readonly property string rpcKeys: "gid,status,totalLength,completedLength,uploadLength,downloadSpeed,uploadSpeed,connections,numSeeders,seeder,infoHash,dir,errorCode,errorMessage,followedBy,verifiedLength,verifyIntegrityPending,files,bittorrent"

    property string secret: ""
    property bool connected: false
    // A connection or auth problem, until it clears
    property string message: ""
    // One-off feedback ("Added 2 downloads")
    property string note: ""
    property bool noteIsError: false
    property var rows: []
    property var rowMap: ({})
    property var speedHistory: []
    property var stat: ({
            "downloadSpeed": 0,
            "uploadSpeed": 0,
            "numActive": 0,
            "numWaiting": 0
        })
    // What finished before we looked (so only new ones get a toast)
    property var known: ({})
    property bool primed: false
    property double lastSampleAt: 0
    // How far the current burst has got, for the bar's ring: gid -> [done, total]
    property var burst: ({})
    // The stopped list is only read again when aria2's counters say it changed
    property string stoppedKey: ""
    property var stoppedCache: []

    readonly property int running: rows.filter(r => r.state === "downloading" || r.state === "seeding" || r.state === "checking").length
    readonly property bool down: !connected && secret !== ""
    readonly property int pollMs: isOpen || stat.numActive > 0 ? 1000 : 5000

    // Called once from shell.qml so the singleton exists, and watches, from the start
    function start(): void {
        refresh();
    }

    function say(text: string, isError: bool): void {
        note = text;
        noteIsError = isError;
        noteTimer.restart();
    }

    function notify(title: string, body: string, urgent: bool): void {
        const cmd = ["notify-send", "-a", "Downloads", "-i", "folder-download"];
        if (urgent)
            cmd.push("-u", "critical");
        // Names come from the other side: keep angle brackets out of the notification text
        const clean = t => String(t).replace(/</g, "‹").replace(/>/g, "›");
        Quickshell.execDetached(cmd.concat([clean(title), clean(body)]));
    }

    // ---- Talking to aria2 ------------------------------------------------------
    function rpc(method: string, params: var, cb: var): void {
        const xhr = new XMLHttpRequest();
        xhr.open("POST", Config.aria2Url);
        xhr.setRequestHeader("Content-Type", "application/json");
        xhr.onreadystatechange = function () {
            if (xhr.readyState !== XMLHttpRequest.DONE)
                return;
            // aria2 answers a failed call (bad gid, wrong secret) with HTTP 400 and the error as
            // JSON: that is a reply, not a lost connection
            if (xhr.status === 200 || xhr.status === 400) {
                let res = null;
                try {
                    res = JSON.parse(xhr.responseText);
                } catch (e) {
                    message = "aria2 sent a reply that could not be read";
                    return;
                }
                if (cb)
                    cb(res);
            } else if (connected) {
                connected = false;
                stoppedKey = "";
                stat = {
                    "downloadSpeed": 0,
                    "uploadSpeed": 0,
                    "numActive": 0,
                    "numWaiting": 0
                };
                pushStatus();
            }
        };
        xhr.send(JSON.stringify({
            "jsonrpc": "2.0",
            "id": "qs",
            "method": method,
            "params": params
        }));
    }

    // aria2.* methods take the secret as their first parameter
    function call(method: string, params: var, cb: var): void {
        rpc(method, ["token:" + secret].concat(params), cb);
    }

    // Several calls in one request, run in order: [[method, params], ...]
    function batch(calls: var, cb: var): void {
        if (calls.length === 0)
            return;
        rpc("system.multicall", [calls.map(c => ({
                        "methodName": c[0],
                        "params": ["token:" + secret].concat(c[1])
                    }))], cb);
    }

    function firstError(res: var): string {
        if (res.error)
            return res.error.message;
        const list = res.result || [];
        for (let i = 0; i < list.length; i++) {
            if (list[i] && list[i].code)
                return list[i].message;
        }
        return "";
    }

    function refresh(): void {
        if (secret === "")
            return;
        const t = "token:" + secret;
        const calls = [
            {
                "methodName": "aria2.tellActive",
                "params": [t, rpcKeys.split(",")]
            },
            {
                "methodName": "aria2.tellWaiting",
                "params": [t, 0, 100, rpcKeys.split(",")]
            },
            {
                "methodName": "aria2.getGlobalStat",
                "params": [t]
            }
        ];
        // Newest first with a negative offset; asked for only when the counters changed
        if (stoppedKey === "")
            calls.push({
                "methodName": "aria2.tellStopped",
                "params": [t, -1, 30, rpcKeys.split(",")]
            });
        rpc("system.multicall", [calls], function (res) {
            const r = res.result;
            if (!r) {
                message = res.error ? res.error.message : "unexpected reply from aria2";
                return;
            }
            if (r[0] && r[0].code) {
                message = r[0].message === "Unauthorized" ? "aria2 rejected the RPC secret" : r[0].message;
                return;
            }
            connected = true;
            message = "";
            const active = r[0][0] || [];
            const waiting = r[1][0] || [];
            const st = r[2][0] || {};
            const key = st.numStopped === undefined ? "" : st.numStopped + ":" + st.numStoppedTotal;
            if (r[3] && r[3][0]) {
                stoppedCache = r[3][0];
                stoppedKey = key;
            } else if (key === "" || key !== stoppedKey) {
                stoppedKey = "";
            }
            ingest(active, waiting, stoppedCache, st);
        });
    }

    function ingest(active: var, waiting: var, stopped: var, st: var): void {
        waiting.forEach((d, i) => d._pos = i + 1);
        // A finished magnet link leaves a "[METADATA]" stub pointing at the real download
        const real = stopped.filter(d => !(d.followedBy && d.followedBy.length > 0));
        const arr = active.concat(waiting, real).map(d => Aria2.toRow(d));
        const map = {};
        arr.forEach(r => map[r.gid] = r);
        rowMap = map;
        rows = arr;
        stat = {
            "downloadSpeed": Number(st.downloadSpeed || 0),
            "uploadSpeed": Number(st.uploadSpeed || 0),
            "numActive": Number(st.numActive || 0),
            "numWaiting": Number(st.numWaiting || 0)
        };
        pushSpeed(stat.downloadSpeed);
        announce(real);
        progressSee(active, real);
        pushStatus();
    }

    // One sample a second in the history, however slowly we poll: skipped seconds are zeros,
    // so the graph keeps its time scale
    function pushSpeed(v: real): void {
        const now = Date.now();
        const gap = lastSampleAt > 0 ? Math.min(historyLength, Math.max(1, Math.round((now - lastSampleAt) / 1000))) : 1;
        lastSampleAt = now;
        if (v === 0 && speedHistory.length >= historyLength && speedHistory.every(x => x === 0))
            return;
        let h = speedHistory.slice();
        for (let i = 1; i < gap; i++)
            h.push(0);
        h.push(v);
        speedHistory = h.length > historyLength ? h.slice(h.length - historyLength) : h;
    }

    // A toast for what finished or failed since the last look (never for what was already there)
    function announce(stopped: var): void {
        const k = known;
        stopped.forEach(function (d) {
            if (k[d.gid])
                return;
            k[d.gid] = true;
            if (!primed)
                return;
            const name = Aria2.nameOf(d);
            if (d.status === "complete")
                notify("Download finished", name, false);
            else if (d.status === "error")
                notify("Download failed", name + (d.errorMessage ? ": " + d.errorMessage : ""), true);
        });
        known = k;
        primed = true;
    }

    // The bar's disc: how many are running, waiting, how fast
    function pushStatus(): void {
        DownloadStatus.active = stat.numActive;
        DownloadStatus.waiting = stat.numWaiting;
        DownloadStatus.speed = stat.downloadSpeed;
        if (stat.numActive === 0 && stat.numWaiting === 0) {
            burst = {};
            DownloadStatus.progress = -1;
        }
    }

    // How far the running downloads have got, for the bar's ring. Everything seen running since
    // things were last idle counts byte for byte, and what finished counts whole, so the ring
    // does not fall back when one of several completes.
    function progressSee(active: var, stopped: var): void {
        const b = burst;
        const running = {};
        active.forEach(function (d) {
            running[d.gid] = true;
            const total = Number(d.totalLength || 0);
            if (total > 0)
                b[d.gid] = [Number(d.completedLength || 0), total];
        });
        stopped.forEach(function (d) {
            if (running[d.gid] || b[d.gid] === undefined)
                return;
            if (d.status === "complete")
                b[d.gid] = [b[d.gid][1], b[d.gid][1]];
            else
                delete b[d.gid];
        });
        let done = 0;
        let total = 0;
        Object.keys(b).forEach(function (g) {
            done += b[g][0];
            total += b[g][1];
        });
        DownloadStatus.progress = total > 0 ? Math.min(1, done / total) : 0;
    }

    // ---- Adding ------------------------------------------------------------------
    function isDuplicate(url: string): bool {
        return rows.some(r => r.live && r.uris.indexOf(url) >= 0);
    }

    // Where a download goes: a folder by file type, or aria2's own default
    function optsFor(url: string): var {
        const o = {};
        if (Config.downloadAutoCategory) {
            const c = Aria2.categoryDir(url, Config.downloadCategories);
            if (c !== "")
                o["dir"] = Config.home + "/" + c;
        }
        return o;
    }

    // Links and magnets, one per line or space. Returns how many downloads it started.
    function addText(text: string): int {
        const calls = [];
        let dups = 0;
        let bad = "";
        const seen = {};
        text.split(/\s+/).filter(t => t.length > 0).forEach(function (t) {
            if (!/^(magnet:|https?:|ftp:|sftp:)/i.test(t)) {
                if (bad === "")
                    bad = t;
                return;
            }
            if (seen[t] || isDuplicate(t)) {
                dups++;
                return;
            }
            seen[t] = true;
            calls.push(["aria2.addUri", [[t], optsFor(t)]]);
        });
        if (calls.length > 0)
            batch(calls, function (res) {
                const err = firstError(res);
                if (err !== "")
                    say(err, true);
                refresh();
            });
        const n = calls.length;
        if (bad !== "")
            say("Not a link: " + (bad.length > 40 ? bad.slice(0, 40) + "…" : bad), true);
        else if (n > 0)
            say(n === 1 ? "Added 1 download" : "Added " + n + " downloads" + (dups > 0 ? " · " + dups + " already in the list" : ""), false);
        else if (dups > 0)
            say(dups === 1 ? "Already in the list" : dups + " already in the list", true);
        return n;
    }

    // ---- What the panel asks for ------------------------------------------------------
    function togglePause(gid: string): void {
        const r = rowMap[gid];
        if (!r)
            return;
        const pausable = r.state === "downloading" || r.state === "seeding" || r.state === "checking" || r.state === "queued";
        if (!pausable && r.state !== "paused")
            return;
        call(pausable ? "aria2.forcePause" : "aria2.unpause", [gid], function (res) {
            if (res.error)
                say(res.error.message, true);
            refresh();
        });
    }

    // Cancels a live download or forgets a finished one. Files are only ever deleted for an
    // unfinished download's leftovers, never for finished data.
    function remove(gid: string): void {
        const r = rowMap[gid];
        if (!r)
            return;
        const forget = function () {
            call("aria2.removeDownloadResult", [gid], function () {
                stoppedKey = "";
                refresh();
            });
        };
        if (r.live)
            call("aria2.forceRemove", [gid], forget);
        else
            forget();
    }

    function clearFinished(): void {
        call("aria2.purgeDownloadResult", [], function () {
            stoppedKey = "";
            refresh();
        });
    }

    // A failed download is added again with the same link, folder and headers
    function retry(gid: string): void {
        const r = rowMap[gid];
        if (!r || r.state !== "failed") {
            say("Nothing to retry", true);
            return;
        }
        const uris = r.isBt ? (r.link !== "" ? [r.link] : []) : r.uris;
        if (uris.length === 0)
            return;
        call("aria2.getOption", [gid], function (res) {
            const src = res.result || {};
            const o = {};
            ["dir", "header", "referer", "user-agent", "http-user", "http-passwd", "out", "checksum", "max-download-limit"].forEach(function (k) {
                if (src[k] !== undefined && src[k] !== "")
                    o[k] = src[k];
            });
            call("aria2.addUri", [uris, o], function (add) {
                if (add.error) {
                    say(add.error.message, true);
                    return;
                }
                call("aria2.removeDownloadResult", [gid], function () {
                    stoppedKey = "";
                    refresh();
                });
            });
        });
    }

    function open(gid: string): void {
        const r = rowMap[gid];
        if (r && r.path !== "")
            Quickshell.execDetached(["sh", "-c", "xdg-open \"$1\" || gio open \"$1\"", "sh", r.path]);
    }

    function reveal(gid: string): void {
        const r = rowMap[gid];
        if (r && r.path !== "")
            Quickshell.execDetached([Config.terminal, "--title", Config.fileManager, "-e", Config.fileManager, r.path]);
    }

    function startAria(): void {
        Quickshell.execDetached(["systemctl", "--user", "start", "aria2"]);
        message = "";
        Qt.callLater(refresh);
    }

    // The bar's disc asks for what was dropped on it to be added
    Connections {
        target: DownloadStatus

        function onAddRequested(text: string): void {
            const n = dl.addText(text);
            DownloadStatus.added(n);
            if (n === 0 && dl.note !== "")
                dl.notify("Not added", dl.note, false);
        }
    }

    FileView {
        id: secretFile

        path: Config.aria2SecretFile
        printErrors: false
        onLoaded: {
            dl.secret = text().trim();
            dl.refresh();
        }
    }

    // The secret may not be there yet at login: keep asking until it is
    Timer {
        interval: 5000
        repeat: true
        running: dl.secret === ""
        onTriggered: {
            secretFile.reload();
            dl.message = "Can't read the RPC secret at " + Config.aria2SecretFile;
        }
    }

    // Live while the panel is open or something runs, a slow look otherwise
    Timer {
        interval: dl.pollMs
        repeat: true
        running: dl.secret !== ""
        onTriggered: dl.refresh()
    }

    Timer {
        id: noteTimer

        interval: 4000
        onTriggered: dl.note = ""
    }

}
