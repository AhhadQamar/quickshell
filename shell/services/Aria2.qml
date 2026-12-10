pragma Singleton
import QtQuick
import Quickshell

// Pure helpers for aria2: sizes, speeds and times as text, and aria2's status objects turned
// into the rows the downloads panel draws. No state and no UI, so services/Downloads only keeps
// what it shows. (Batch patterns, mirrors, cURL and video pages come in a later pass.)

Singleton {
    function bytes(n: real): string {
        const units = ["B", "KB", "MB", "GB", "TB"];
        let i = 0;
        n = Number(n);
        while (n >= 1024 && i < 4) {
            n /= 1024;
            i++;
        }
        return (i === 0 ? n.toFixed(0) : n.toFixed(1)) + " " + units[i];
    }

    function rate(n: real): string {
        return bytes(n) + "/s";
    }

    function dur(sec: real): string {
        sec = Math.round(sec);
        const h = Math.floor(sec / 3600);
        const m = Math.floor((sec % 3600) / 60);
        if (h > 0)
            return h + "h " + m + "m";
        if (m > 0)
            return m + "m " + (sec % 60) + "s";
        return sec + "s";
    }

    function basename(p: string): string {
        return p.split("/").pop();
    }

    function uriName(u: string): string {
        const clean = u.split("#")[0].split("?")[0].split("/").pop();
        try {
            return decodeURIComponent(clean);
        } catch (e) {
            return clean;
        }
    }

    function extOf(url: string): string {
        const m = /\.([A-Za-z0-9]{1,8})$/.exec(url.split("#")[0].split("?")[0]);
        return m ? m[1].toLowerCase() : "";
    }

    // The folder (relative to $HOME) for a link, from the categories in Config ("" = none)
    function categoryDir(url: string, cats: var): string {
        const e = extOf(url);
        if (e === "")
            return "";
        for (let i = 0; i < cats.length; i++) {
            if (cats[i].exts.indexOf(e) >= 0)
                return cats[i].dir;
        }
        return "";
    }

    // The picture family of a file name: download | video | file | archive
    function kindOf(name: string): string {
        const e = extOf(name);
        if (["mp4", "webm", "mkv", "avi", "mov", "m4v", "mp3", "flac", "ogg", "opus", "m4a", "wav"].indexOf(e) >= 0)
            return "video";
        if (["zip", "rar", "7z", "tar", "gz", "xz", "bz2", "zst", "tgz", "iso"].indexOf(e) >= 0)
            return "archive";
        if (["pdf", "doc", "docx", "xls", "xlsx", "ppt", "pptx", "odt", "epub", "txt", "csv", "json"].indexOf(e) >= 0)
            return "file";
        return "download";
    }

    function nameOf(d: var): string {
        if (d.bittorrent && d.bittorrent.info && d.bittorrent.info.name)
            return d.bittorrent.info.name;
        const f = d.files && d.files[0];
        if (f && f.path)
            return basename(f.path);
        if (f && f.uris && f.uris.length > 0)
            return uriName(f.uris[0].uri);
        return d.infoHash || d.gid;
    }

    // aria2 status object -> row
    function toRow(d: var): var {
        const total = Number(d.totalLength || 0);
        const done = Number(d.completedLength || 0);
        const up = Number(d.uploadLength || 0);
        const bt = !!d.bittorrent;
        const files = d.files || [];
        const uris = [];
        files.forEach(function (f) {
            (f.uris || []).forEach(function (u) {
                if (uris.indexOf(u.uri) < 0)
                    uris.push(u.uri);
            });
        });
        let name = nameOf(d);
        const metadata = name.indexOf("[METADATA]") === 0;
        if (metadata)
            name = "Magnet link";
        const checking = d.verifiedLength !== undefined || d.verifyIntegrityPending === "true";
        let state = "queued";
        switch (d.status) {
        case "active":
            state = checking ? "checking" : (d.seeder === "true" ? "seeding" : "downloading");
            break;
        case "paused":
            state = "paused";
            break;
        case "complete":
            state = "done";
            break;
        case "error":
            state = "failed";
            break;
        case "removed":
            state = "cancelled";
            break;
        }
        let magnet = "";
        if (d.infoHash)
            magnet = "magnet:?xt=urn:btih:" + d.infoHash + "&dn=" + encodeURIComponent(name);
        const dir = d.dir || "";
        let path = files.length > 0 && files[0].path ? files[0].path : dir;
        if (bt && d.bittorrent.mode === "multi" && dir !== "")
            path = dir + "/" + name;
        return {
            "gid": d.gid,
            "name": name,
            "state": state,
            "live": d.status === "active" || d.status === "waiting" || d.status === "paused",
            "total": total,
            "done": done,
            "fraction": checking ? Math.min(1, Number(d.verifiedLength || 0) / Math.max(1, total)) : (total > 0 ? Math.min(1, done / total) : 0),
            "speed": Number(d.downloadSpeed || 0),
            "upSpeed": Number(d.uploadSpeed || 0),
            "ratio": done > 0 ? up / done : 0,
            "conns": Number(d.connections || 0),
            "error": d.errorMessage || "",
            "dir": dir,
            "path": path,
            "isBt": bt,
            "complete": total > 0 && done >= total,
            "metadata": metadata,
            "pos": d._pos || 0,
            "link": bt ? magnet : (uris[0] || ""),
            "uris": uris,
            "kind": kindOf(name)
        };
    }

    // The one line under a row's name
    function statusLine(m: var): string {
        if (m.statusText)
            return m.statusText;
        switch (m.state) {
        case "failed":
            return (m.error !== "" ? m.error : "Failed") + (m.isBt ? "" : "  ·  R to retry");
        case "done":
            return "Done · " + bytes(m.total);
        case "cancelled":
            return "Cancelled";
        case "queued":
            return "Queued #" + m.pos + (m.total > 0 ? " · " + bytes(m.total) : "");
        case "paused":
            return "Paused · " + bytes(m.done) + (m.total > 0 ? " of " + bytes(m.total) : "");
        case "checking":
            return "Checking files… " + Math.floor(m.fraction * 100) + "%";
        case "seeding":
            return "Seeding · ↑ " + rate(m.upSpeed) + " · ratio " + m.ratio.toFixed(2);
        default:
            if (m.metadata)
                return "Fetching magnet metadata… · " + m.conns + (m.conns === 1 ? " peer" : " peers");
            let s = bytes(m.done) + " of " + bytes(m.total);
            if (m.speed > 0)
                s += " · " + rate(m.speed);
            if (m.speed > 0 && m.total > m.done)
                s += " · " + dur((m.total - m.done) / m.speed) + " left";
            return s;
        }
    }

    // The row's status as the panel's rows used to know it: running | paused | done
    function panelStatus(state: string): string {
        if (state === "done" || state === "seeding")
            return "done";
        if (state === "paused" || state === "queued" || state === "failed" || state === "cancelled")
            return "paused";
        return "running";
    }

    // A path with the home folder written as ~
    function tidy(path: string): string {
        const h = Config.home;
        return h !== "" && path.indexOf(h) === 0 ? "~" + path.slice(h.length) : path;
    }

    // Names come from the other side: keep angle brackets out of notification text
    function defang(t: string): string {
        return String(t).replace(/</g, "\u2039").replace(/>/g, "\u203a");
    }
}
