pragma Singleton
import QtQuick
import Quickshell
import qs.core

// What the panel's plain keys do to the chosen (or ticked) downloads, plus the detail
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
    // A plain key pressed while the list has the keyboard (the way the old panel worked):
    // choosing, tabs, and what acts on the chosen or ticked downloads. `c` is the chosen
    // download or null, `ids` the gids a key acts on. True when the key was ours.
    function plain(event: var, c: var, ids: var): bool {
        const v = DownloadView;
        const shift = (event.modifiers & Qt.ShiftModifier) !== 0;
        switch (event.key) {
        case Qt.Key_Down:
        case Qt.Key_J:
            v.move(1);
            break;
        case Qt.Key_Up:
        case Qt.Key_K:
            v.move(-1);
            break;
        case Qt.Key_PageDown:
            v.move(6);
            break;
        case Qt.Key_PageUp:
            v.move(-6);
            break;
        case Qt.Key_Home:
            v.cursor = 0;
            break;
        case Qt.Key_End:
            v.cursor = Math.max(0, v.shown.length - 1);
            break;
        case Qt.Key_L:
            if (shift)
                DownloadQueue.cycleGlobal("max-overall-download-limit");
            else
                v.pickTab((v.tab + 1) % v.tabIds.length);
            break;
        case Qt.Key_Right:
        case Qt.Key_Tab:
            v.pickTab((v.tab + 1) % v.tabIds.length);
            break;
        case Qt.Key_Left:
        case Qt.Key_Backtab:
        case Qt.Key_H:
            v.pickTab((v.tab + v.tabIds.length - 1) % v.tabIds.length);
            break;
        case Qt.Key_Space:
            ids.forEach(g => Downloads.togglePause(g));
            break;
        case Qt.Key_S:
            if (shift)
                v.cycleSort();
            else if (c)
                v.tick(c.gid);
            break;
        case Qt.Key_V:
            DownloadAdd.pasteClipboard();
            break;
        case Qt.Key_G:
            DownloadGrabs.grabLink(DownloadAdd.clipText);
            break;
        case Qt.Key_Delete:
        case Qt.Key_Backspace:
            ids.forEach(g => Downloads.remove(g));
            v.ticked = {};
            break;
        case Qt.Key_R:
            if (shift)
                DownloadAdd.retryAllFailed();
            else
                ids.forEach(g => Downloads.retry(g));
            break;
        case Qt.Key_U:
            if (c)
                DownloadQueue.move(c.gid, "up");
            break;
        case Qt.Key_D:
            if (c)
                DownloadQueue.move(c.gid, "down");
            break;
        case Qt.Key_T:
            if (c && shift)
                DownloadQueue.move(c.gid, "top");
            break;
        case Qt.Key_M:
            if (c)
                DownloadQueue.cycleLimit(c.gid);
            break;
        case Qt.Key_Plus:
        case Qt.Key_Equal:
            DownloadQueue.stepParallel(1);
            break;
        case Qt.Key_Minus:
        case Qt.Key_Underscore:
            DownloadQueue.stepParallel(-1);
            break;
        case Qt.Key_O:
            if (c)
                Downloads.open(c.gid);
            break;
        case Qt.Key_F:
            if (c)
                Downloads.reveal(c.gid);
            break;
        case Qt.Key_Y:
            if (c)
                copyLink(c.gid);
            break;
        case Qt.Key_P:
            if (shift)
                DownloadSchedule.pauseAllToggle();
            else if (c)
                DownloadTorrent.openFor(c.gid);
            break;
        case Qt.Key_C:
            Downloads.clearFinished();
            break;
        case Qt.Key_Z:
            DownloadSchedule.setSchedule(!DownloadSchedule.schedOn);
            break;
        case Qt.Key_W:
            DownloadSchedule.cycleWhenDone();
            break;
        case Qt.Key_Q:
            DownloadGrabs.cycleQuality();
            break;
        case Qt.Key_X:
            DownloadCleanup.start();
            break;
        default:
            return false;
        }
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
