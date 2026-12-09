pragma Singleton
import QtQuick
import Quickshell

// The month's data counter. aria2 keeps no total, so this adds up how far each download has got
// between looks. A download added here counts from zero; one that was already running when first
// seen counts what it does from then on, unless it plainly began just now. With
// Config.downloadMonthlyCapGB you are told at 80% and at 100%, and with downloadPauseAtCap
// everything also pauses at 100% and carries on when the next month starts.

Singleton {
    id: us

    property var usage: ({
            "month": "",
            "down": 0,
            "up": 0,
            "history": {},
            "warn": 0,
            "capPaused": false
        })
    // gid -> [bytes done, bytes uploaded] at the last look
    property var last: ({})
    // gids of downloads added through the shell
    property var fresh: ({})
    property bool ready: false

    readonly property string text: usage.month === "" ? "" : Aria2.bytes(usage.down) + (Config.downloadMonthlyCapGB > 0 ? " of " + Config.downloadMonthlyCapGB + " GB" : "") + " this month"

    function roll(m: string): var {
        const old = usage;
        const h = Object.assign({}, old.history || {});
        if (old.month !== "")
            h[old.month] = {
                "down": old.down,
                "up": old.up
            };
        const keys = Object.keys(h).sort();
        while (keys.length > 12)
            delete h[keys.shift()];
        // The limit starts over, and so does anything it paused
        if (old.capPaused)
            DownloadSchedule.releaseHeld();
        return {
            "month": m,
            "down": 0,
            "up": 0,
            "history": h,
            "warn": 0,
            "capPaused": false
        };
    }

    function add(down: real, up: real): void {
        if (down <= 0 && up <= 0)
            return;
        const m = LinkParse.monthKey(new Date());
        const u = usage.month === m ? usage : roll(m);
        usage = Object.assign({}, u, {
            "down": u.down + down,
            "up": u.up + up
        });
        checkCap();
        DownloadSettings.later();
    }

    // aria2's raw statuses. `stopped`: the list is of finished downloads, which were not running
    // a moment ago.
    function see(list: var, stopped: bool): void {
        let dd = 0;
        let uu = 0;
        const secs = Downloads.pollMs / 1000;
        list.forEach(function (d) {
            const done = Number(d.completedLength || 0);
            const up = Number(d.uploadLength || 0);
            // The torrent a magnet link turns into starts from nothing too
            if (d.followedBy && fresh[d.gid])
                d.followedBy.forEach(g => fresh[g] = true);
            const prev = last[d.gid];
            if (prev === undefined) {
                const speed = Number(d.downloadSpeed || 0);
                if (ready && (fresh[d.gid] || (!stopped && done <= speed * secs * 1.5 + 65536))) {
                    dd += done;
                    uu += up;
                }
            } else {
                if (done > prev[0])
                    dd += done - prev[0];
                if (up > prev[1])
                    uu += up - prev[1];
            }
            last[d.gid] = [done, up];
        });
        // Old entries are dropped, oldest first, so the table cannot grow for ever
        const ks = Object.keys(last);
        if (ks.length > 600)
            ks.slice(0, 200).forEach(k => delete last[k]);
        add(dd, uu);
    }

    // A video grab's stream: bytes so far (the first look counts what is there if it is small
    // enough to have come in the last moment)
    function grab(key: string, done: real): void {
        const prev = last[key];
        last[key] = [done, 0];
        if (prev === undefined) {
            if (done < 2097152)
                add(done, 0);
        } else if (done > prev[0]) {
            add(done - prev[0], 0);
        }
    }

    function checkCap(): void {
        const cap = Number(Config.downloadMonthlyCapGB) * 1e9;
        if (cap <= 0)
            return;
        const frac = usage.down / cap;
        const w = frac >= 1 ? 2 : (frac >= 0.8 ? 1 : 0);
        if (w <= usage.warn)
            return;
        const pause = w === 2 && Config.downloadPauseAtCap;
        usage = Object.assign({}, usage, {
            "warn": w,
            "capPaused": pause
        });
        Downloads.notify(w === 2 ? "Monthly limit reached" : "80% of the monthly limit used", Aria2.bytes(usage.down) + " of " + Config.downloadMonthlyCapGB + " GB" + (pause ? "\nDownloads are paused until next month" : ""), w === 2);
        if (pause)
            DownloadSchedule.pauseEverything();
        DownloadSettings.save();
    }

    // qs ipc call downloads usage
    function summary(): string {
        const m = usage.month === "" ? LinkParse.monthKey(new Date()) : usage.month;
        return m + ": " + Aria2.bytes(usage.down) + " downloaded, " + Aria2.bytes(usage.up) + " uploaded" + (Config.downloadMonthlyCapGB > 0 ? " (limit " + Config.downloadMonthlyCapGB + " GB)" : "");
    }
}
