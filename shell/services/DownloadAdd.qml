pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Everything that puts a download into aria2: links, magnets, mirrors and checksums
// ("url1 url2 #sha256=..."), batch patterns ([01-10]), a copied cURL command, .torrent and
// .metalink files, drops, the clipboard, and a new link for a failed download. services/LinkParse
// understands the text; this decides what to do with it. The panel's rows and the aria2 calls
// live in services/Downloads.

Singleton {
    id: add

    // What was added last, so the clipboard does not offer it again
    property string lastAdded: ""
    // A link on the clipboard, offered by the panel (empty when there is none)
    property string clipText: ""
    // Which of Config.downloadFolders new downloads from the panel go to
    property int savePick: 0
    readonly property var saveLabels: Config.downloadFolders.map(f => f.label !== "" ? f.label : "Auto")

    function saveDir(): string {
        const p = Config.downloadFolders[savePick];
        return p && p.dir !== "" ? Config.home + "/" + p.dir : "";
    }

    // True, so a key handler can hand the key back as used
    function cycleSave(): bool {
        savePick = (savePick + 1) % Config.downloadFolders.length;
        return true;
    }
    property bool clipSeeded: false
    // .torrent / .metalink files waiting to be read
    property var fileJobs: []

    readonly property var retryKeep: ["dir", "header", "referer", "user-agent", "http-user", "http-passwd", "ftp-user", "ftp-passwd", "out", "checksum", "max-download-limit"]

    // Where a download goes: the chosen folder, else a folder by file type, else aria2's own
    function baseOpts(name: string, dir: string): var {
        const o = {};
        let d = dir;
        if (d === "" && Config.downloadAutoCategory) {
            const c = Aria2.categoryDir(name, Config.downloadCategories);
            if (c !== "")
                d = Config.home + "/" + c;
        }
        if (d !== "")
            o["dir"] = d;
        if (DownloadSchedule.holdNew)
            o["pause"] = "true";
        return o;
    }

    function isDuplicate(url: string): bool {
        return Downloads.rows.some(r => r.live && r.uris.indexOf(url) >= 0);
    }

    // A failed row that has this link
    function failedRowFor(url: string): var {
        return Downloads.rows.find(r => r.state === "failed" && !r.isBt && r.uris.indexOf(url) >= 0) ?? null;
    }

    // Login and headers a cURL command brought, as aria2 options
    function headerOpts(o: var, opts: var): void {
        const headers = (o.headers || []).slice();
        if (o.cookie && o.cookie !== "")
            headers.push("Cookie: " + o.cookie);
        if (headers.length > 0)
            opts["header"] = headers;
        if (o.referer && o.referer !== "")
            opts["referer"] = o.referer;
        if (o.ua && o.ua !== "")
            opts["user-agent"] = o.ua;
        if (o.user && o.user !== "") {
            opts["http-user"] = o.user;
            opts["http-passwd"] = o.pass || "";
            opts["ftp-user"] = o.user;
            opts["ftp-passwd"] = o.pass || "";
        }
    }

    // One download with its own headers: what "Copy as cURL" holds, or `addx`
    function addRich(o: var, dir: string): int {
        if (isDuplicate(o.url)) {
            Downloads.say("Already in the list", true);
            return 0;
        }
        const opts = baseOpts(o.out && o.out !== "" ? o.out : o.url, dir);
        headerOpts(o, opts);
        if (o.out && o.out !== "")
            opts["out"] = o.out;
        Downloads.call("aria2.addUri", [[o.url].concat(o.mirrors || []), opts], function (res) {
            Downloads.say(res.error ? res.error.message : "Added 1 download" + waitNote(), !!res.error);
            Downloads.refresh();
        });
        return 1;
    }

    // qs ipc call downloads addx '{...}'
    function addSpec(spec: string): string {
        let o = null;
        try {
            o = JSON.parse(spec);
        } catch (e) {
            return "error: not JSON";
        }
        if (!o || typeof o.url !== "string" || !/^(https?|ftp|sftp):\/\//i.test(o.url))
            return "error: needs a \"url\"";
        let dir = typeof o.dir === "string" ? o.dir : "";
        if (dir !== "" && dir.charAt(0) !== "/")
            dir = Config.home + "/" + dir;
        const n = addRich({
            "url": o.url,
            "mirrors": Array.isArray(o.mirrors) ? o.mirrors : [],
            "headers": Array.isArray(o.headers) ? o.headers : [],
            "cookie": o.cookie || "",
            "referer": o.referer || "",
            "ua": o.userAgent || "",
            "user": o.user || "",
            "pass": o.pass || "",
            "out": o.out || ""
        }, dir);
        return n > 0 ? "ok" : "skipped";
    }

    // The words of the text, with file:// and ~/ turned into paths
    function tokensOf(text: string): var {
        return text.split(/\s+/).filter(t => t.length > 0).map(function (tok) {
            let t = tok;
            if (t.indexOf("file://") === 0) {
                try {
                    t = decodeURIComponent(t.slice(7));
                } catch (e) {
                    t = t.slice(7);
                }
            }
            if (t.indexOf("~/") === 0)
                t = Config.home + t.slice(1);
            return {
                "raw": tok,
                "t": t
            };
        });
    }

    function waitNote(): string {
        return DownloadSchedule.holdNew ? "  \u00b7  waits for " + Config.downloadSchedule.start : "";
    }

    function addedNote(n: int, dups: int, retried: int, bad: string, cut: bool, probing: int): void {
        if (bad !== "") {
            Downloads.say("Not a link or .torrent path: " + (bad.length > 40 ? bad.slice(0, 40) + "…" : bad), true);
        } else if (n > 0 && probing === n) {
            Downloads.say(probing === 1 ? "Checking the link…" : "Checking " + probing + " links…", false);
        } else if (n > 0) {
            let msg = (n === 1 ? "Added 1 download" : "Added " + n + " downloads") + waitNote();
            if (dups > 0)
                msg += "  ·  " + dups + " already in the list";
            if (cut)
                msg += "  ·  batch cut at 1000";
            Downloads.say(msg, false);
        } else if (retried > 0) {
            Downloads.say(retried === 1 ? "It failed before  ·  trying it again" : "Trying " + retried + " that failed before again", false);
        } else if (dups > 0) {
            Downloads.say(dups === 1 ? "Already in the list" : dups + " already in the list", true);
        }
    }

    // Add whatever text holds. `preview`: with the panel open, a single plain link is looked at
    // first. `extra`: aria2 options for every download made (the preview sheet's Replace and
    // Keep both). Returns how many downloads it made.
    function addText(text: string, dir: string, preview: bool, extra: var): int {
        if (preview && DownloadPreview.maybe(text, dir))
            return 0;
        if (/^\s*curl\s/.test(text)) {
            const c = LinkParse.parseCurl(text);
            if (c.error) {
                Downloads.say(c.error, true);
                return 0;
            }
            const n = addRich(c, dir);
            if (n > 0)
                lastAdded = text.trim();
            return n;
        }
        const calls = [];
        const seen = {};
        let added = 0;
        let dups = 0;
        let retried = 0;
        let probing = 0;
        let cut = false;
        let bad = "";
        tokensOf(text).forEach(function (w) {
            // video: grab: playlist: send a link to yt-dlp, direct: to aria2, whatever it looks like
            const pm = /^(video|grab|playlist|direct):/i.exec(w.t);
            const force = pm ? pm[1].toLowerCase() : "";
            const t = pm ? w.t.slice(pm[0].length) : w.t;
            const route = /^https?:\/\//i.test(t) && force !== "direct" ? (force !== "" ? "video" : LinkParse.routeOf(t, Config.downloadVideoSites)) : "file";
            if (route === "video") {
                if (DownloadGrabs.add(t, force === "playlist"))
                    added++;
                else
                    dups++;
            } else if (route === "probe") {
                if (isDuplicate(t) || DownloadGrabs.isProbing(t)) {
                    dups++;
                } else {
                    DownloadGrabs.probe(t, dir);
                    added++;
                    probing++;
                }
            } else if (/^(magnet:|https?:|ftp:|sftp:)/i.test(t)) {
                const p = LinkParse.parseToken(t, 1000);
                cut = cut || p.cut;
                p.groups.forEach(function (uris) {
                    // The same link as one that failed: that one is tried again, not a second row
                    const failed = failedRowFor(uris[0]);
                    if (failed && !seen[uris[0]]) {
                        seen[uris[0]] = true;
                        Downloads.retry(failed.gid);
                        retried++;
                        return;
                    }
                    if (seen[uris[0]] || isDuplicate(uris[0])) {
                        dups++;
                        return;
                    }
                    seen[uris[0]] = true;
                    const opts = DownloadTorrent.metaOpts(uris[0], baseOpts(uris[0], dir));
                    if (extra)
                        Object.keys(extra).forEach(k => opts[k] = extra[k]);
                    if (p.checksum !== "")
                        opts["checksum"] = p.checksum;
                    calls.push(["aria2.addUri", [uris, opts]]);
                    added++;
                });
            } else if (t.charAt(0) === "/" && /\.torrent$/i.test(t)) {
                queueFile(t, "aria2.addTorrent", DownloadTorrent.pickOpts(baseOpts(t, dir)));
                added++;
            } else if (t.charAt(0) === "/" && /\.(metalink|meta4)$/i.test(t)) {
                queueFile(t, "aria2.addMetalink", DownloadTorrent.metaOpts(t, baseOpts(t, dir)));
                added++;
            } else if (bad === "") {
                bad = w.raw;
            }
        });
        if (calls.length > 0)
            Downloads.batch(calls, function (res) {
                const err = Downloads.firstError(res);
                if (err !== "")
                    Downloads.say(err, true);
                Downloads.refresh();
            });
        if (added > 0)
            lastAdded = text.trim();
        addedNote(added, dups, retried, bad, cut, probing);
        return added;
    }

    // Straight to aria2, no questions asked (a link already known to be a file)
    function addFile(url: string, dir: string, extra: var): int {
        return addText("direct:" + url, dir, false, extra);
    }

    // Something was dropped on the bar's disc: it is told how many downloads that made, and a
    // no is also said out loud, since the panel's own note is not on screen
    function addFromBar(text: string): void {
        const n = addText(text, saveDir(), false, null);
        DownloadStatus.added(n);
        if (n === 0 && Downloads.note !== "")
            Downloads.notify("Not added", Downloads.note, false);
    }

    function handleDrop(drop: var): void {
        const text = LinkParse.dropText(drop);
        drop.acceptProposedAction();
        if (text === "")
            Downloads.say("Nothing to download in that", true);
        else
            addText(text, saveDir(), true, null);
    }

    function queueFile(path: string, method: string, opts: var): void {
        const jobs = fileJobs.slice();
        jobs.push({
            "path": path,
            "method": method,
            "opts": opts
        });
        fileJobs = jobs;
        pumpFiles();
    }

    function pumpFiles(): void {
        if (fileReader.running || fileJobs.length === 0)
            return;
        fileReader.job = fileJobs[0];
        fileReader.command = ["base64", "-w0", fileJobs[0].path];
        fileReader.running = true;
    }

    // ---- The clipboard ---------------------------------------------------------
    function readClip(): void {
        clipText = "";
        if (!clipProc.running)
            clipProc.running = true;
    }

    function setClip(text: string): void {
        const t = text.trim();
        const looksLikeLink = t.length > 0 && t.length < 4000 && t.split(/\s+/).some(x => /^(magnet:|https?:\/\/|ftp:\/\/|sftp:\/\/)/i.test(x) || /^\/.+\.(torrent|metalink|meta4)$/i.test(x));
        clipText = looksLikeLink && t !== lastAdded ? t : "";
    }

    function pasteClipboard(): void {
        if (clipText === "") {
            Downloads.say("No link on the clipboard", true);
            return;
        }
        addText(clipText, saveDir(), true, null);
        clipText = "";
    }

    // Links copied while Config.downloadClipboardAdd is on are added at once
    function captureClip(line: string): void {
        if (!clipSeeded) {
            clipSeeded = true;   // the first answer is what was already there
            return;
        }
        const t = line.trim();
        if (t === "" || t === lastAdded || !LinkParse.isFileLink(t, Config.downloadCategories))
            return;
        if (addText(t, "", false, null) > 0)
            Downloads.notify("Download started", Aria2.defang(t.length > 90 ? t.slice(0, 90) + "…" : t), false);
    }

    // ---- Failed downloads ------------------------------------------------------
    function retryAllFailed(): void {
        const failed = Downloads.rows.filter(r => r.state === "failed");
        if (failed.length === 0)
            Downloads.say("Nothing to retry", true);
        failed.forEach(r => Downloads.retry(r.gid));
    }

    // A failed download whose link died gets a new one on the same row: the folder, the file name
    // (so the partial file is carried on) and the settings stay; a copied cURL command brings
    // fresh cookies and headers. Returns true when it was started.
    function relink(gid: string, text: string): bool {
        const r = Downloads.rowMap[gid];
        const refuse = function (why) {
            Downloads.say(why, true);
            return false;
        };
        if (!r)
            return refuse("That download is gone");
        if (r.isBt)
            return refuse("A torrent has no link to replace");
        if (r.state !== "failed")
            return refuse("Only a failed download can take a new link");
        const t = text.trim();
        let c = null;
        let url = t.split(/\s+/)[0] || "";
        if (/^curl\s/.test(t)) {
            c = LinkParse.parseCurl(t);
            if (c.error)
                return refuse(c.error);
            url = c.url;
        } else if (!/^(https?|ftp|sftp):\/\//i.test(url)) {
            return refuse("That is not a link");
        }
        if (r.uris.indexOf(url) < 0 && isDuplicate(url))
            return refuse("That link is already in the list");
        Downloads.call("aria2.getOption", [gid], function (res) {
            const src = res.result || {};
            const o = {};
            retryKeep.forEach(function (k) {
                if (src[k] !== undefined && src[k] !== "")
                    o[k] = src[k];
            });
            if (o["dir"] === undefined && r.dir !== "")
                o["dir"] = r.dir;
            // The same file name as before, so the partial file is found and carried on
            const dir = o["dir"] || "";
            if (o["out"] === undefined && r.path !== "")
                o["out"] = dir !== "" && r.path.indexOf(dir + "/") === 0 ? r.path.slice(dir.length + 1) : Aria2.basename(r.path);
            if (c !== null)
                headerOpts(c, o);
            // If it cannot be carried on it fails loudly rather than start a second copy
            o["continue"] = "true";
            o["auto-file-renaming"] = "false";
            if (DownloadSchedule.holdNew)
                o["pause"] = "true";
            Downloads.call("aria2.addUri", [[url], o], function (made) {
                if (made.error) {
                    Downloads.say(made.error.message, true);
                    return;
                }
                lastAdded = t;
                Downloads.say(r.done > 0 ? "New link set  ·  carrying on from " + Aria2.bytes(r.done) : "New link set", false);
                Downloads.call("aria2.removeDownloadResult", [gid], function () {
                    Downloads.refresh();
                });
            });
        });
        return true;
    }

    Process {
        id: clipProc

        command: ["wl-paste", "--no-newline", "--type", "text"]
        stdout: StdioCollector {
            onStreamFinished: add.setClip(text)
        }
        onExited: (exitCode, exitStatus) => {
            if (exitCode !== 0)
                add.clipText = "";
        }
    }

    // Copied links that are files, when Config.downloadClipboardAdd is on
    Process {
        id: clipWatch

        command: ["wl-paste", "--type", "text", "--watch", "sh", "-c", "tr '\n' ' '; echo"]
        running: Config.downloadClipboardAdd
        stdout: SplitParser {
            onRead: line => add.captureClip(line)
        }
    }

    // .torrent / .metalink files are read as base64 and handed to aria2
    Process {
        id: fileReader

        // Held here, not looked up in fileJobs, because the exit handler drops it from the
        // queue and the output may still be on its way
        property var job: null

        stdout: StdioCollector {
            onStreamFinished: {
                const job = fileReader.job;
                if (job && text.trim().length > 0) {
                    Downloads.call(job.method, [text.trim(), [], job.opts], function (res) {
                        if (res.error)
                            Downloads.say(res.error.message, true);
                        Downloads.refresh();
                    });
                }
            }
        }
        onExited: (exitCode, exitStatus) => {
            if (exitCode !== 0 && fileReader.job)
                Downloads.say("Couldn't read " + fileReader.job.path, true);
            add.fileJobs = add.fileJobs.slice(1);
            add.pumpFiles();
        }
    }
}
