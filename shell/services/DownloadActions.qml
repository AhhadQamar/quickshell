pragma Singleton
import QtQuick
import Quickshell
import qs.core

// What the panel's Ctrl+key shortcuts do to the chosen (or ticked) downloads, plus the detail
// sheet and copying a link. The panel owns what is chosen and typed; this only acts.

Singleton {
    id: ac

    // Which tab a download belongs to: active | queued | failed | done
    function group(state: string): string {
        if (state === "downloading" || state === "seeding" || state === "checking")
            return "active";
        if (state === "queued" || state === "paused")
            return "queued";
        if (state === "failed" || state === "cancelled")
            return "failed";
        return "done";
    }

    // The tool buttons next to the tabs: picture, whether it is switched on, what hovering says,
    // what a click does
    readonly property var tools: [
        {
            "glyph": Downloads.running > 0 ? Icons.pause : Icons.play,
            "on": false,
            "tip": Downloads.running > 0 ? "Pause all" : "Resume all",
            "go": () => DownloadSchedule.pauseAllToggle()
        },
        {
            "glyph": Icons.trash,
            "on": false,
            "tip": "Clear finished",
            "go": () => Downloads.clearFinished()
        },
        {
            "glyph": Icons.calendar,
            "on": DownloadSchedule.schedOn,
            "tip": DownloadSchedule.schedOn ? "Schedule on: " + Config.downloadSchedule.start + " \u2013 " + Config.downloadSchedule.stop : "Schedule: only download " + Config.downloadSchedule.start + " \u2013 " + Config.downloadSchedule.stop,
            "go": () => DownloadSchedule.setSchedule(!DownloadSchedule.schedOn)
        },
        {
            "glyph": Icons.power,
            "on": DownloadSchedule.whenDone !== "none",
            "tip": DownloadSchedule.actionLeft > 0 ? DownloadSchedule.whenLabel(DownloadSchedule.whenDone) + " in " + DownloadSchedule.actionLeft + " s, click to cancel" : "When finished: " + DownloadSchedule.whenLabel(DownloadSchedule.whenDone),
            "go": () => DownloadSchedule.actionLeft > 0 ? DownloadSchedule.cancelAction() : DownloadSchedule.cycleWhenDone()
        },
        {
            "glyph": Icons.refresh,
            "on": false,
            "tip": "Clean up leftovers",
            "go": () => DownloadCleanup.start()
        }
    ]

    // The Ctrl+key shortcuts. `c`: the chosen row (or null); `ids`: what to act on (the ticked
    // rows, else the chosen one). Returns true when the key was used.
    function key(event: var, c: var, ids: var): bool {
        const shift = (event.modifiers & Qt.ShiftModifier) !== 0;
        const k = event.key;
        if (k === Qt.Key_P && shift)
            DownloadSchedule.pauseAllToggle();
        else if (k === Qt.Key_P)
            ids.forEach(g => Downloads.togglePause(g));
        else if (k === Qt.Key_R && shift)
            DownloadAdd.retryAllFailed();
        else if (k === Qt.Key_R)
            ids.forEach(g => Downloads.retry(g));
        else if (k === Qt.Key_T && c)
            DownloadTorrent.openFor(c.gid);
        else if ((k === Qt.Key_Up || k === Qt.Key_Down) && c)
            DownloadQueue.move(c.gid, shift ? "top" : (k === Qt.Key_Up ? "up" : "down"));
        else if (k === Qt.Key_M && c)
            DownloadQueue.cycleLimit(c.gid);
        else if (k === Qt.Key_L)
            DownloadQueue.cycleGlobal(shift ? "max-overall-upload-limit" : "max-overall-download-limit");
        else if (k === Qt.Key_Plus || k === Qt.Key_Equal)
            DownloadQueue.stepParallel(1);
        else if (k === Qt.Key_Minus)
            DownloadQueue.stepParallel(-1);
        else if (k === Qt.Key_S)
            DownloadSchedule.setSchedule(!DownloadSchedule.schedOn);
        else if (k === Qt.Key_W)
            DownloadSchedule.cycleWhenDone();
        else if (k === Qt.Key_X)
            DownloadCleanup.start();
        else if (k === Qt.Key_Q)
            DownloadGrabs.cycleQuality();
        else if (k === Qt.Key_O && c)
            Downloads.reveal(c.gid);
        else if (k === Qt.Key_D)
            Downloads.clearFinished();
        else if (k === Qt.Key_I && c)
            detail(c.gid);
        else if (k === Qt.Key_Y && c)
            copyLink(c.gid);
        else
            return false;
        return true;
    }

    function copyLink(gid: string): void {
        const r = Downloads.rowMap[gid];
        if (!r || r.link === "") {
            Downloads.say("No link to copy", true);
            return;
        }
        Quickshell.execDetached(["wl-copy", "--", r.link]);
        Downloads.say("Link copied", false);
    }

    // Everything about one download on the question sheet. aria2 is asked for what the list
    // does not carry (files, connections, seeders).
    function detail(gid: string): void {
        const r = Downloads.rowMap[gid];
        if (!r)
            return;
        if (DownloadGrabs.isGrab(gid)) {
            sheet(r, {});
            return;
        }
        Downloads.call("aria2.tellStatus", [gid, ["files", "connections", "numSeeders", "seeder"]], function (res) {
            sheet(r, res.result || {});
        });
    }

    function sheet(r: var, x: var): void {
        const row = DownloadPreview.row;
        const out = [];
        const pct = r.total > 0 ? "  ·  " + Math.round(100 * r.done / r.total) + "%" : "";
        out.push(row("Progress", Aria2.bytes(r.done) + (r.total > 0 ? " of " + Aria2.bytes(r.total) : "") + pct, ""));
        let speed = Aria2.rate(r.speed);
        if (r.isBt)
            speed += "  ·  ↑ " + Aria2.rate(r.upSpeed) + "  ·  ratio " + r.ratio.toFixed(2);
        if (x.connections !== undefined)
            speed += "  ·  " + x.connections + " connections" + (x.numSeeders !== undefined && r.isBt ? ", " + x.numSeeders + " seeders" : "");
        out.push(row("Speed", speed, ""));
        out.push(row("Folder", r.dir !== "" ? Aria2.tidy(r.dir) : "not known yet", ""));
        out.push(row("Link", r.link !== "" ? r.link : "none", ""));
        if (x.files)
            out.push(row("Files", x.files.length + (x.files.length === 1 ? " file" : " files"), ""));
        if (r.error !== "")
            out.push(row("Error", r.error, "bad"));
        DownloadPreview.ask("detail", r.name, Aria2.statusLine(r), out, "Close", null);
    }
}
