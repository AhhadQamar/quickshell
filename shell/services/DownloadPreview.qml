pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Looks at a link before it is added, when the panel is open: downloads/preview.py asks the
// server for the name, the size and whether it can be resumed, and checks the room in the folder
// and whether a file of that name is already there. The answer fills the panel's question sheet
// (Download / Keep both / Replace / Resume / Start over). Config.downloadPreview chooses between
// asking, a one-line note, or no look at all.

Singleton {
    id: pv

    property bool busy: false
    property string buf: ""
    property var req: null

    // The question sheet: the panel draws it while `open` is true
    property bool open: false
    property string kind: ""
    property string title: ""
    property string sub: ""
    // [{label, value, tone: "" | "warn" | "bad"}]
    property var lines: []
    property string yes: ""
    // A second way to say yes (Replace, Start over); "" = none. Its key is R.
    property string alt: ""
    property var pending: null

    // A single plain link, not a video page and not one carrying options of its own
    function linkOf(text: string): string {
        const t = text.trim();
        if (/\s/.test(t) || !/^https?:\/\//i.test(t) || t.indexOf("|") >= 0 || /#(sha|md5)/i.test(t))
            return "";
        return LinkParse.routeOf(t, Config.downloadVideoSites) === "video" ? "" : t;
    }

    function folderFor(url: string, dir: string): string {
        return DownloadAdd.baseOpts(url, dir)["dir"] || Config.home + "/Downloads";
    }

    // Starts the look. Returns true when the text was taken over (the add waits for the answer).
    function maybe(text: string, dir: string): bool {
        if (Config.downloadPreview === "off" || !Downloads.isOpen || open || DownloadTorrent.open)
            return false;
        const url = linkOf(text);
        if (url === "" || DownloadAdd.isDuplicate(url))
            return false;
        if (busy) {
            Downloads.say("Still looking at the last link", true);
            return true;
        }
        busy = true;
        buf = "";
        req = {
            "url": url,
            "dir": dir,
            "target": folderFor(url, dir)
        };
        Downloads.say("Looking at the link…", false);
        proc.command = ["sh", "-c", Config.pyLauncher, "sh", Quickshell.shellPath("downloads/preview.py"), url, req.target];
        proc.running = true;
        return true;
    }

    function finished(): void {
        const r = req;
        busy = false;
        req = null;
        if (r === null)
            return;
        let d = null;
        try {
            d = JSON.parse(buf);
        } catch (e) {
            d = null;
        }
        // A web page behind a link that did not say so is a video's job
        const page = d && d.ok && d.page && d.status < 400 && LinkParse.routeOf(r.url, Config.downloadVideoSites) === "probe";
        if (page) {
            if (DownloadGrabs.add(r.url, false) && Downloads.isOpen)
                Downloads.say("It is a web page  \u00b7  looking for a video", false);
            return;
        }
        // The panel was put away while it looked: add it as it was asked
        if (!Downloads.isOpen) {
            DownloadAdd.addFile(r.url, r.dir, null);
            return;
        }
        if (Config.downloadPreview === "note" && d && d.ok && d.status < 400 && !d.exists) {
            DownloadAdd.addFile(r.url, r.dir, null);
            Downloads.say(d.name + "  ·  " + (d.size !== null ? Aria2.bytes(d.size) : "size not given"), false);
            return;
        }
        show(r, d);
    }

    function row(label: string, value: string, tone: string): var {
        return {
            "label": label,
            "value": value,
            "tone": tone
        };
    }

    function show(r: var, d: var): void {
        const out = [];
        let ok = "Download";
        let other = "";
        if (d === null || !d.ok) {
            title = r.url.length > 70 ? r.url.slice(0, 70) + "…" : r.url;
            sub = "No answer from the server";
            out.push(row("Error", d && d.error ? d.error : "it did not reply", "bad"));
            ok = "Try anyway";
        } else {
            const short = d.size !== null && d.free !== null && d.size > d.free;
            title = d.name;
            sub = (d.size !== null ? Aria2.bytes(d.size) : "Size not given") + (d.type !== "" ? "  ·  " + d.type : "");
            if (d.status >= 400) {
                out.push(row("Server", "answered " + d.status, "bad"));
                ok = "Try anyway";
            }
            // A file of that name is already there: keep both, replace it, or skip (Cancel).
            // An unfinished one is carried on, or started over.
            if (d.exists && d.status < 400) {
                const have = d.have !== null && d.have !== undefined ? Aria2.bytes(d.have) : "a folder";
                out.push(row(d.partial ? "Unfinished" : "Already there", d.partial ? "a partial copy is in that folder" : have + (d.modified ? "  ·  " + Qt.formatDate(new Date(d.modified * 1000), "d MMM yyyy") : ""), "warn"));
                ok = d.partial ? "Resume" : "Keep both";
                other = d.partial ? "Start over" : "Replace";
            }
            out.push(row("From", d.host, ""));
            out.push(row("Save to", Aria2.tidy(r.target) + (d.free !== null ? "  ·  " + Aria2.bytes(d.free) + " free" : ""), short ? "bad" : ""));
            if (short)
                out.push(row("", "There is not enough room for it", "bad"));
            out.push(row("Resume", d.resume === true ? "can be resumed" : (d.resume === false ? "must finish in one go" : "not said"), d.resume === false ? "warn" : ""));
        }
        kind = "preview";
        lines = out;
        yes = ok;
        alt = other;
        pending = {
            "url": r.url,
            "dir": r.dir,
            "exists": !!(d && d.exists),
            "partial": !!(d && d.partial),
            "path": d && d.path ? d.path : ""
        };
        open = true;
    }

    // A question that is not about a link (the clean-up asks before it deletes)
    function ask(what: string, head: string, line: string, facts: var, ok: string, payload: var): void {
        kind = what;
        title = head;
        sub = line;
        lines = facts;
        yes = ok;
        alt = "";
        pending = payload;
        open = true;
    }

    function close(): void {
        open = false;
        lines = [];
        alt = "";
        pending = null;
    }

    function accept(): void {
        if (!open)
            return;
        const d = pending;
        const what = kind;
        close();
        if (what === "detail")
            return;
        if (what === "cleanup") {
            DownloadCleanup.remove(d);
            return;
        }
        // The config has continue=true, which would treat a finished file of the same name as
        // the start of this one: Keep both turns that off so aria2 numbers the new file instead.
        // (An unfinished file is simply carried on.)
        DownloadAdd.addFile(d.url, d.dir, d.exists && !d.partial ? {
            "continue": "false"
        } : null);
    }

    // The sheet's second answer: Replace (the file there is overwritten) or Start over (the
    // partial copy and its control file are removed first)
    function alternate(): void {
        if (!open || alt === "")
            return;
        const d = pending;
        close();
        const opts = {
            "continue": "false",
            "allow-overwrite": "true",
            "auto-file-renaming": "false"
        };
        if (d.partial && d.path !== "")
            wipeThen([d.path, d.path + ".aria2"], function () {
                DownloadAdd.addFile(d.url, d.dir, opts);
            });
        else
            DownloadAdd.addFile(d.url, d.dir, opts);
    }

    // Removes files, then carries on
    function wipeThen(paths: var, then: var): void {
        if (wipe.running)
            return;
        wipe.then = then;
        wipe.command = ["rm", "-f", "--"].concat(paths);
        wipe.running = true;
    }

    // Keys while the sheet is up. Returns true when it used the key.
    function key(event: var): bool {
        if (!open)
            return false;
        if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter)
            accept();
        else if (event.key === Qt.Key_R && alt !== "")
            alternate();
        else if (event.key === Qt.Key_Escape)
            close();
        return true;
    }

    Process {
        id: proc

        stdout: SplitParser {
            onRead: line => pv.buf += line
        }
        onExited: pv.finished()
    }

    Process {
        id: wipe

        property var then: null

        onExited: {
            if (wipe.then)
                wipe.then();
            wipe.then = null;
        }
    }
}
