pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Music downloads: one yt-dlp at a time, with the settings of your ytm aliases
// (~/.config/yt-dlp/music.conf): ~/Music/Artist/Album/Title.m4a, tags and cover. A finished
// download makes the library rescan. (aria2 downloads are services/DownloadStatus.)

Singleton {
    id: root

    // [{ id, target, mode, title, state: queued | running, pct }]
    property var jobs: []
    property int jobSeq: 0
    property int runningJob: 0
    property string lastError: ""
    // YouTube ids yt-dlp has already filed (its download archive)
    property var archive: ({})
    property var archiveBuf: ({})
    readonly property int count: jobs.length
    readonly property bool active: jobs.length > 0
    readonly property real pct: {
        for (const j of jobs) {
            if (j.state === "running")
                return j.pct;
        }
        return 0;
    }

    signal finished(var job)
    signal failed(var job, string message)

    function videoId(u: string): string {
        const m = /[?&]v=([\w-]{11})/.exec(u || "");
        return m ? m[1] : "";
    }

    function downloaded(p: string): bool {
        const id = videoId(p);
        return id !== "" && archive[id] === true;
    }

    function jobFor(target: string): var {
        for (const j of jobs) {
            if (j.target === target)
                return j;
        }
        return null;
    }

    // target: a URL, "ytsearch1:words" or "browse:<album id>". mode: track | album.
    // False when it was refused or is already in the queue.
    function download(target: string, mode: string, title: string): bool {
        if (!target || (!Music.isRemote(target) && target.indexOf("ytsearch") !== 0 && target.indexOf("browse:") !== 0))
            return false;
        if (jobFor(target) !== null)
            return false;
        jobSeq++;
        jobs = jobs.concat([
            {
                "id": jobSeq,
                "target": target,
                "mode": mode === "album" ? "album" : "track",
                "title": title || target,
                "state": "queued",
                "pct": 0
            }
        ]);
        pump();
        return true;
    }

    function patchJob(id: int, patch: var): void {
        jobs = jobs.map(j => j.id === id ? Object.assign({}, j, patch) : j);
    }

    function pump(): void {
        if (proc.running)
            return;
        for (const j of jobs) {
            if (j.state === "queued") {
                runningJob = j.id;
                lastError = "";
                patchJob(j.id, {
                    "state": "running"
                });
                proc.command = ["bash", Quickshell.shellPath("music/dl.sh"), j.mode, j.target];
                proc.running = true;
                return;
            }
        }
    }

    function onLine(line: string): void {
        if (line.indexOf("PCT ") === 0) {
            const f = line.trim().split(/\s+/);
            const pct = parseFloat(f[1]);
            const idx = parseInt(f[2]);
            const n = parseInt(f[3]);
            if (!isFinite(pct))
                return;
            // A playlist is one bar across all its songs
            const all = isFinite(idx) && isFinite(n) && n > 1 ? ((idx - 1) + pct / 100) / n * 100 : pct;
            patchJob(runningJob, {
                "pct": Math.min(99, all)
            });
        } else if (line.indexOf("ERROR") === 0) {
            lastError = line.replace(/^ERROR:\s*(\[[^\]]*\]\s*)?/, "").slice(0, 120);
        }
    }

    function onExit(code: int): void {
        let job = null;
        for (const j of jobs) {
            if (j.id === runningJob)
                job = j;
        }
        jobs = jobs.filter(j => j.id !== runningJob);
        runningJob = 0;
        if (job !== null) {
            if (code === 0) {
                finished(job);
                Quickshell.execDetached(["notify-send", "-a", "Music", "Downloaded", job.title]);
            } else {
                const why = lastError !== "" ? lastError : "yt-dlp stopped (exit " + code + ")";
                failed(job, why);
                Quickshell.execDetached(["notify-send", "-a", "Music", "-u", "critical", "Download failed: " + job.title, why]);
            }
        }
        loadArchive();
        MusicLibrary.scan();
        pump();
    }

    function loadArchive(): void {
        if (archiveProc.running)
            return;
        archiveBuf = {};
        archiveProc.running = true;
    }

    Component.onCompleted: loadArchive()

    Process {
        id: proc

        stdout: SplitParser {
            onRead: line => root.onLine(line)
        }
        onExited: code => root.onExit(code)
    }

    // ~/Music/.yt-dlp-archive.txt: lines of "youtube <id>"
    Process {
        id: archiveProc

        command: ["sh", "-c", "cat \"$1\" 2>/dev/null; true", "sh", Config.musicDir + "/.yt-dlp-archive.txt"]
        stdout: SplitParser {
            onRead: line => {
                const f = line.trim().split(" ");
                if (f.length >= 2)
                    root.archiveBuf[f[1]] = true;
            }
        }
        onExited: root.archive = root.archiveBuf
    }
}
