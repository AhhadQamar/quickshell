pragma Singleton
import QtQuick
import Quickshell

// Where a download stands in aria2's queue, and its own speed limit.

Singleton {
    id: q

    // aria2's global options (speed limits, how many at once), as last read
    property var globalOpt: ({})

    readonly property var limitPresets: [0, 524288, 1048576, 2097152, 5242880, 10485760]

    function limitLabel(v: real): string {
        return v === 0 ? "Unlimited" : Aria2.bytes(v) + "/s";
    }

    // For a chip: "∞" for no limit
    function limitShort(v: real): string {
        return v === 0 ? "\u221e" : Aria2.bytes(v) + "/s";
    }

    // how: "top" | "up" | "down". Only waiting or paused aria2 downloads have a place in the queue.
    function move(gid: string, how: string): void {
        const r = Downloads.rowMap[gid];
        if (!r || DownloadGrabs.isGrab(gid) || (r.state !== "queued" && r.state !== "paused")) {
            Downloads.say("Only a waiting download can move in the queue", true);
            return;
        }
        Downloads.call("aria2.changePosition", how === "top" ? [gid, 0, "POS_SET"] : [gid, how === "up" ? -1 : 1, "POS_CUR"], function () {
            Downloads.refresh();
        });
    }

    // One download's own speed limit: steps through the presets
    function cycleLimit(gid: string): void {
        const r = Downloads.rowMap[gid];
        if (!r || DownloadGrabs.isGrab(gid) || !r.live) {
            Downloads.say("Nothing here to limit", true);
            return;
        }
        Downloads.call("aria2.getOption", [gid], function (res) {
            const cur = Number((res.result || {})["max-download-limit"] || 0);
            const next = limitPresets[(limitPresets.indexOf(cur) + 1) % limitPresets.length];
            Downloads.call("aria2.changeOption", [gid, {
                    "max-download-limit": String(next)
                }], function (r2) {
                Downloads.say(r2.error ? r2.error.message : "Limit for this download: " + limitLabel(next), !!r2.error);
                Downloads.refresh();
            });
        });
    }

    function loadGlobal(): void {
        Downloads.call("aria2.getGlobalOption", [], function (res) {
            if (res.result)
                globalOpt = res.result;
        });
    }

    function setGlobal(key: string, value: string): void {
        const o = {};
        o[key] = String(value);
        Downloads.call("aria2.changeGlobalOption", [o], function (res) {
            if (res.error)
                Downloads.say(res.error.message, true);
            loadGlobal();
        });
    }

    // key: max-overall-download-limit | max-overall-upload-limit
    function cycleGlobal(key: string): void {
        const cur = Number(globalOpt[key] || 0);
        const next = limitPresets[(limitPresets.indexOf(cur) + 1) % limitPresets.length];
        setGlobal(key, String(next));
        Downloads.say((key.indexOf("upload") >= 0 ? "Upload" : "Download") + " limit: " + limitLabel(next), false);
    }

    function parallel(): int {
        return Number(globalOpt["max-concurrent-downloads"] || 1);
    }

    function stepParallel(delta: int): void {
        const n = Math.max(1, Math.min(16, parallel() + delta));
        setGlobal("max-concurrent-downloads", String(n));
        Downloads.say("At most " + n + " downloads at once", false);
    }
}
