pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Sweeps up what failed downloads left behind: orphaned .aria2 files with their half-written
// data (in the downloads folder and the type folders) and yt-dlp's day-old partial files.
// downloads/leftovers.py finds them, shows them on the question sheet, and later removes exactly
// the ones you agreed to. What aria2 and the video grabs use right now is left alone.

Singleton {
    id: cl

    property bool busy: false
    property string buf: ""
    property string mode: ""
    property var req: null

    function request(active: var): var {
        const dirs = [];
        const add = function (d) {
            if (d !== "" && dirs.indexOf(d) < 0)
                dirs.push(d);
        };
        add(DownloadQueue.globalOpt["dir"] || Config.home + "/Downloads");
        Config.downloadCategories.forEach(c => add(Config.home + "/" + c.dir));
        DownloadGrabs.grabs.forEach(j => (j.parts || []).forEach(p => active.push(p)));
        return {
            "aria_dirs": dirs,
            "video_dirs": Config.downloadCleanupVideoDirs.map(d => Config.home + "/" + d),
            "active": active,
            "min_age_min": 10,
            "video_age_h": 24
        };
    }

    function run(m: string, r: var): void {
        mode = m;
        buf = "";
        proc.command = ["sh", "-c", Config.pyLauncher, "sh", Quickshell.shellPath("downloads/leftovers.py"), m, JSON.stringify(r)];
        proc.running = true;
    }

    function start(): void {
        if (busy || DownloadPreview.open || DownloadTorrent.open)
            return;
        busy = true;
        Downloads.say("Looking for leftovers…", false);
        Downloads.batch([["aria2.tellActive", [["files"]]], ["aria2.tellWaiting", [0, 1000, ["files"]]]], function (res) {
            const parts = res.result || [];
            // If aria2 did not answer, everything would look abandoned: stop here
            if (parts.length !== 2 || !Array.isArray(parts[0]) || !Array.isArray(parts[1])) {
                busy = false;
                Downloads.say("aria2 did not answer, so nothing was touched", true);
                return;
            }
            const active = [];
            parts.forEach(function (part) {
                (part[0] || []).forEach(function (d) {
                    (d.files || []).forEach(function (f) {
                        if (f.path) {
                            active.push(f.path);
                            active.push(f.path + ".aria2");
                        }
                    });
                });
            });
            req = request(active);
            run("scan", req);
        });
    }

    function finished(): void {
        busy = false;
        let d = null;
        try {
            d = JSON.parse(buf);
        } catch (e) {
            d = null;
        }
        if (d === null || d.ok !== true) {
            Downloads.say("The clean-up did not answer", true);
            return;
        }
        if (mode === "delete") {
            Downloads.say(d.removed === 0 ? "Nothing was removed" : "Removed " + d.removed + (d.removed === 1 ? " file" : " files") + "  ·  freed " + Aria2.bytes(d.freed) + (d.failed > 0 ? "  ·  " + d.failed + " could not be removed" : ""), d.failed > 0);
            return;
        }
        if (d.count === 0) {
            Downloads.say("Nothing to clean up", false);
            return;
        }
        const lines = d.items.slice(0, 6).map(i => DownloadPreview.row(i.kind === "aria2" ? "download" : "video", i.name + "  ·  " + Aria2.bytes(i.size), ""));
        if (d.items.length > 6)
            lines.push(DownloadPreview.row("", "and " + (d.items.length - 6) + " more", ""));
        DownloadPreview.ask("cleanup", "Clean up leftovers", d.count + (d.count === 1 ? " leftover" : " leftovers") + "  ·  " + Aria2.bytes(d.total), lines, "Delete", {
            "paths": d.items.reduce((a, i) => a.concat(i.paths), [])
        });
    }

    // Removes the files that were agreed to
    function remove(pending: var): void {
        busy = true;
        run("delete", Object.assign({}, req, {
            "paths": pending.paths
        }));
    }

    Process {
        id: proc

        stdout: SplitParser {
            onRead: line => cl.buf += line
        }
        onExited: cl.finished()
    }
}
