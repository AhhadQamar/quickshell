pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Video grabs: a link to a web page goes to yt-dlp, which merges, tags and follows your own
// ~/.config/yt-dlp. Each grab is a row in the same list as aria2's downloads (see
// services/Downloads, which merges `asRows` in). A link that could be a page or a file is asked
// about first by downloads/probe.sh (a HEAD request). Two yt-dlp slots, four probe slots.

Singleton {
    id: gr

    property var grabs: []
    property int seq: 0
    // Which of Config.downloadVideoQualities new grabs use
    property int quality: 0
    property var probeQueue: []

    readonly property int activeCount: grabs.filter(j => j.state === "downloading" || j.state === "merging").length
    readonly property int waitingCount: grabs.filter(j => j.state === "queued").length
    readonly property real speed: grabs.reduce((a, j) => a + (j.state === "downloading" ? j.speed : 0), 0)
    readonly property bool busy: activeCount > 0 || waitingCount > 0 || probeQueue.length > 0
    readonly property var asRows: grabs.map((j, i) => toRow(j, i))

    function isGrab(id: string): bool {
        return id.indexOf("yt:") === 0;
    }

    function grabOf(id: string): var {
        return grabs.find(j => j.id === id) ?? null;
    }

    function patch(id: string, p: var): void {
        grabs = grabs.map(j => j.id === id ? Object.assign({}, j, p) : j);
    }

    function qualityDef(): var {
        const q = Config.downloadVideoQualities;
        return q[Math.max(0, Math.min(q.length - 1, quality))];
    }

    function cycleQuality(): void {
        quality = (quality + 1) % Config.downloadVideoQualities.length;
        Downloads.say("Video quality: " + qualityDef().label, false);
    }

    // ---- Page or file? ---------------------------------------------------------
    function probe(url: string, dir: string): void {
        probeQueue = probeQueue.concat([
            {
                "url": url,
                "dir": dir
            }
        ]);
        pumpProbes();
    }

    function isProbing(url: string): bool {
        return probeQueue.some(q => q.url === url) || [pa, pb, pc, pd].some(p => p.running && p.url === url);
    }

    function pumpProbes(): void {
        [pa, pb, pc, pd].forEach(function (slot) {
            if (slot.running || probeQueue.length === 0)
                return;
            const q = probeQueue[0];
            probeQueue = probeQueue.slice(1);
            slot.url = q.url;
            slot.dir = q.dir;
            slot.verdict = "";
            slot.command = ["sh", Quickshell.shellPath("downloads/probe.sh"), q.url];
            slot.running = true;
        });
    }

    function probed(url: string, dir: string, verdict: string): void {
        if (verdict === "page") {
            if (add(url, false))
                Downloads.say("It is a web page  ·  looking for a video", false);
        } else {
            DownloadAdd.addFile(url, dir, null);
        }
        pumpProbes();
    }

    // ---- Grabs ---------------------------------------------------------------
    function make(o: var): var {
        seq++;
        return {
            "id": "yt:" + seq,
            "url": o.url,
            "title": o.title || o.url,
            "state": o.state || "queued",
            "pct": 0,
            "done": 0,
            "total": 0,
            "speed": 0,
            "eta": 0,
            "error": o.error || "",
            "path": "",
            "part": "",
            "parts": [],
            "quality": o.quality,
            "args": o.args || [],
            "audioOnly": o.audioOnly === true,
            "playlist": o.playlist === true,
            "sawVideo": false,
            "stopReq": "",
            "archived": false
        };
    }

    function add(url: string, playlist: bool): bool {
        if (grabs.some(j => j.url === url && j.state !== "failed" && j.state !== "done")) {
            Downloads.say("Already grabbing that", true);
            return false;
        }
        const q = qualityDef();
        const hold = DownloadSchedule.holdNew;
        grabs = grabs.concat([make({
                "url": url,
                "state": hold ? "paused" : "queued",
                "quality": q.label,
                "args": q.args,
                "audioOnly": q.audio === true,
                "playlist": playlist
            })]);
        if (hold)
            DownloadSchedule.held[grabs[grabs.length - 1].id] = true;
        pump();
        return true;
    }

    // qs ipc call downloads grab <link>
    function grabLink(text: string): int {
        const m = /(https?:\/\/\S+)/i.exec(text || "");
        if (!m) {
            Downloads.say("Copy a video link first", true);
            return 0;
        }
        const ok = add(m[1], false);
        if (ok)
            Downloads.say("Grabbing the video  ·  " + qualityDef().label, false);
        return ok ? 1 : 0;
    }

    function argsFor(j: var): var {
        const a = ["--newline", "--no-colors", "--progress", "--concurrent-fragments", "8", "--progress-template", "download:GRAB %(progress.downloaded_bytes)s %(progress.total_bytes)s %(progress.total_bytes_estimate)s %(progress.speed)s %(progress.eta)s %(info.vcodec)s %(info.acodec)s %(progress.tmpfilename)s", "--progress-template", "postprocess:POST %(progress.postprocessor)s %(progress.status)s", "--exec", "echo GRABFILE {}", j.playlist ? "--yes-playlist" : "--no-playlist"];
        if (Config.downloadVideoCookies !== "")
            a.push("--cookies-from-browser", Config.downloadVideoCookies);
        return a.concat(j.args, ["--", j.url]);
    }

    function slots(): var {
        return [ga, gb].slice(0, Math.max(1, Math.min(2, Config.downloadVideoParallel)));
    }

    function pump(): void {
        const free = slots().filter(s => !s.running);
        grabs.filter(j => j.state === "queued").slice(0, free.length).forEach(function (j, i) {
            const slot = free[i];
            slot.jobId = j.id;
            // 2>&1: yt-dlp's errors arrive on stdout with the rest
            slot.command = ["sh", "-c", "exec yt-dlp \"$@\" 2>&1", "sh"].concat(argsFor(j));
            patch(j.id, {
                "state": "downloading",
                "stopReq": "",
                "error": "",
                "archived": false
            });
            slot.running = true;
        });
    }

    function stopSlot(id: string): void {
        [ga, gb].forEach(function (s) {
            if (s.running && s.jobId === id)
                s.running = false;
        });
    }

    function onProgress(id: string, j: var, line: string): void {
        const g = LinkParse.parseGrab(line);
        DownloadUsage.grab(id + g.tmp, g.done);
        const frac = g.total > 0 ? Math.min(1, g.done / g.total) : 0;
        let all = frac;
        let saw = j.sawVideo;
        // Video and sound arrive as two downloads: weigh them 85 / 15
        if (!j.audioOnly) {
            if (g.kind === "video") {
                all = 0.85 * frac;
                saw = true;
            } else if (g.kind === "audio" && saw) {
                all = 0.85 + 0.15 * frac;
            }
        }
        const p = {
            "state": "downloading",
            "pct": Math.min(0.99, all),
            "done": g.done,
            "total": g.total,
            "speed": g.speed,
            "eta": g.eta,
            "sawVideo": saw
        };
        if (g.tmp !== "" && g.tmp !== "NA") {
            p["part"] = g.tmp;
            // Video and sound are separate files: remember each of them
            if (j.parts.indexOf(g.tmp) < 0)
                p["parts"] = j.parts.concat([g.tmp]);
            if (j.title === j.url)
                p["title"] = LinkParse.titleFromPart(g.tmp);
        }
        patch(id, p);
    }

    function onLine(id: string, line: string): void {
        const j = grabOf(id);
        if (j === null || j.stopReq !== "")
            return;
        if (line.indexOf("GRAB ") === 0) {
            onProgress(id, j, line);
        } else if (line.indexOf("POST ") === 0) {
            if (/ started$/.test(line))
                patch(id, {
                    "state": "merging",
                    "pct": 0.99,
                    "speed": 0
                });
        } else if (line.indexOf("GRABFILE ") === 0) {
            patch(id, {
                "path": line.slice(9).replace(/^'|'$/g, "")
            });
        } else if (/has already been recorded in the archive/.test(line)) {
            patch(id, {
                "archived": true,
                "error": "Already downloaded (it is in your yt-dlp archive)"
            });
        } else if (line.indexOf("ERROR:") === 0 && /Unsupported URL|No video formats found|no video could be found/i.test(line)) {
            patch(id, {
                "error": "No video found on that page. If it is a file, use direct:link"
            });
        } else if (line.indexOf("ERROR:") === 0) {
            patch(id, {
                "error": line.replace(/^ERROR:\s*(\[[^\]]*\]\s*)?([\w-]{11}:\s*)?/, "").slice(0, 140)
            });
        }
    }

    function onExit(id: string, code: int): void {
        const j = grabOf(id);
        if (j !== null && j.stopReq === "pause") {
            patch(id, {
                "state": "paused",
                "stopReq": "",
                "speed": 0
            });
        } else if (j !== null && j.stopReq === "") {
            if (code === 0 && !j.archived) {
                patch(id, {
                    "state": "done",
                    "pct": 1,
                    "speed": 0,
                    "eta": 0
                });
                Downloads.notify("Download complete", Aria2.defang(j.title), false);
            } else {
                patch(id, {
                    "state": "failed",
                    "speed": 0,
                    "error": j.error !== "" ? j.error : "yt-dlp stopped (exit " + code + ")"
                });
            }
        }
        Downloads.pushStatus();
        pump();
    }

    // ---- What the panel asks for -----------------------------------------------
    function pause(id: string): void {
        const j = grabOf(id);
        if (j === null)
            return;
        if (j.state === "queued") {
            patch(id, {
                "state": "paused"
            });
        } else if (j.state === "downloading" || j.state === "merging") {
            patch(id, {
                "state": "paused",
                "stopReq": "pause",
                "speed": 0
            });
            stopSlot(id);
        }
    }

    function resume(id: string): void {
        const j = grabOf(id);
        if (j !== null && j.state === "paused") {
            patch(id, {
                "state": "queued"
            });
            pump();
        }
    }

    function togglePause(id: string): void {
        const j = grabOf(id);
        // Your own choice: the schedule and the cap no longer own it
        delete DownloadSchedule.held[id];
        if (j !== null && j.state === "paused")
            resume(id);
        else
            pause(id);
    }

    function retry(id: string): void {
        const j = grabOf(id);
        if (j !== null && j.state === "failed") {
            patch(id, {
                "state": "queued",
                "error": "",
                "pct": 0
            });
            pump();
        }
    }

    // Removing a grab that has not finished also deletes what it left behind
    function remove(id: string): void {
        const j = grabOf(id);
        if (j === null)
            return;
        const unfinished = j.state !== "done";
        if (j.state === "downloading" || j.state === "merging") {
            patch(id, {
                "stopReq": "remove"
            });
            stopSlot(id);
        }
        if (unfinished && j.parts.length > 0)
            wipeParts(j.parts);
        grabs = grabs.filter(x => x.id !== id);
        pump();
    }

    function clearFinished(): void {
        grabs = grabs.filter(j => j.state !== "done");
    }

    // For each stream file (Title.f137.mp4.part, Title.f140.m4a.part): the partial, its .ytdl
    // bookkeeping, fragments, and the stream file itself if it had just finished. A second's
    // wait lets yt-dlp finish dying first.
    function wipeParts(parts: var): void {
        const script = "sleep 1; for f in \"$@\"; do rm -f -- \"$f\" \"$f.ytdl\" \"$f\"-Frag*; b=\"${f%.part}\"; if [ \"$b\" != \"$f\" ]; then rm -f -- \"$b\" \"$b.ytdl\"; fi; done";
        Quickshell.execDetached(["sh", "-c", script, "sh"].concat(parts));
    }

    // A grab as a row of the list, shaped like services/Aria2.toRow's
    function toRow(j: var, i: int): var {
        const pct = Math.round(j.pct * 100) + "%";
        let text = "";
        if (j.state === "downloading")
            text = "Video  ·  " + pct + (j.speed > 0 ? "  ·  " + Aria2.rate(j.speed) : "") + (j.eta > 0 ? "  ·  " + Aria2.dur(j.eta) + " left" : "");
        else if (j.state === "merging")
            text = "Merging and tagging…";
        else if (j.state === "paused")
            text = "Paused  ·  " + pct;
        else if (j.state === "queued")
            text = "Waiting for a free slot";
        else if (j.state === "done")
            text = "Done  ·  " + (j.path !== "" ? Aria2.basename(j.path) : j.quality);
        const base = j.path !== "" ? j.path : j.part;
        return {
            "gid": j.id,
            "name": j.title,
            "state": j.state === "merging" ? "downloading" : j.state,
            "live": j.state !== "done" && j.state !== "failed",
            "total": j.total,
            "done": j.done,
            "fraction": j.pct,
            "speed": j.speed,
            "upSpeed": 0,
            "ratio": 0,
            "conns": 0,
            "error": j.error,
            "dir": base !== "" ? base.slice(0, Math.max(0, base.lastIndexOf("/"))) : "",
            "path": j.path,
            "isBt": false,
            "complete": j.state === "done",
            "metadata": false,
            "pos": 1000000 + i,
            "link": j.url,
            "uris": [j.url],
            "kind": "video",
            "statusText": text
        };
    }

    // Two yt-dlp slots
    component GrabProc: Process {
        id: gp

        property string jobId: ""

        stdout: SplitParser {
            onRead: line => gr.onLine(gp.jobId, line)
        }
        onExited: code => gr.onExit(gp.jobId, code)
    }

    // Four slots for "page or file?" questions
    component ProbeProc: Process {
        id: pp

        property string url: ""
        property string dir: ""
        property string verdict: ""

        stdout: SplitParser {
            onRead: line => pp.verdict = line.trim()
        }
        onExited: gr.probed(pp.url, pp.dir, pp.verdict)
    }

    GrabProc {
        id: ga
    }

    GrabProc {
        id: gb
    }

    ProbeProc {
        id: pa
    }

    ProbeProc {
        id: pb
    }

    ProbeProc {
        id: pc
    }

    ProbeProc {
        id: pd
    }
}
