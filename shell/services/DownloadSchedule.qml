pragma Singleton
import QtQuick
import Quickshell

// When downloads may run, and what happens after them. The schedule (Config.downloadSchedule)
// lets downloads run inside its window and holds them outside it; pausing for the schedule or the
// monthly cap is remembered per download (`held`) so only those are let go again. When-done
// (nothing, sleep, hibernate, shut down) starts a 60 s countdown once the last download ends.

Singleton {
    id: sc

    property bool schedOn: false
    property bool windowOpen: true
    property var windowLast: null
    // What the shell itself paused (schedule, monthly cap, "pause all"). Torrents waiting for you
    // to choose their files are never in here: only your choice restarts those.
    property var held: ({})
    property bool holding: false
    // none | suspend | hibernate | poweroff
    property string whenDone: "none"
    property bool seenBusy: false
    property int actionLeft: 0

    // New downloads wait while the schedule's window is closed
    readonly property bool holdNew: schedOn && !windowOpen

    function whenLabel(m: string): string {
        return ({
                "none": "Nothing",
                "suspend": "Sleep",
                "hibernate": "Hibernate",
                "poweroff": "Shut down"
            })[m] || "Nothing";
    }

    // A download was just added: held, if the window is closed
    function added(gid: string): void {
        if (holdNew)
            held[gid] = true;
    }

    // ---- Pausing and letting go -------------------------------------------------
    // Everything running or waiting is paused and remembered as ours. Asks aria2 rather than
    // trusting the list on screen.
    function pauseEverything(): void {
        Downloads.batch([["aria2.tellActive", [["gid"]]], ["aria2.tellWaiting", [0, 1000, ["gid", "status"]]]], function (res) {
            const parts = res.result || [];
            if (parts.length !== 2 || !Array.isArray(parts[0]) || !Array.isArray(parts[1]))
                return;
            const calls = [];
            (parts[0][0] || []).forEach(function (d) {
                calls.push(["aria2.forcePause", [d.gid]]);
                held[d.gid] = true;
            });
            (parts[1][0] || []).forEach(function (d) {
                if (d.status === "waiting") {
                    calls.push(["aria2.forcePause", [d.gid]]);
                    held[d.gid] = true;
                }
            });
            Downloads.batch(calls, function () {
                Downloads.refresh();
            });
        });
        DownloadGrabs.grabs.forEach(function (j) {
            if (j.state === "downloading" || j.state === "merging" || j.state === "queued") {
                held[j.id] = true;
                DownloadGrabs.pause(j.id);
            }
        });
        holding = true;
    }

    // Let go of what the shell paused, and nothing else
    function releaseHeld(): void {
        const ids = Object.keys(held);
        const mine = ids.filter(g => !DownloadGrabs.isGrab(g) && !DownloadTorrent.awaiting[g]);
        const lost = ids.length === 0 && holding;
        held = {};
        holding = false;
        // After a restart the gids are new: all that waits, minus the torrents that wait for a
        // choice, was ours
        if (lost) {
            resumeAll();
            return;
        }
        Downloads.batch(mine.map(g => ["aria2.unpause", [g]]), function () {
            Downloads.refresh();
        });
        ids.filter(g => DownloadGrabs.isGrab(g)).forEach(g => DownloadGrabs.resume(g));
    }

    // Resume everything that is paused, except the torrents that wait for you to choose files
    function resumeAll(): void {
        held = {};
        holding = false;
        Downloads.batch([["aria2.tellWaiting", [0, 1000, ["gid", "status"]]]], function (res) {
            const parts = res.result || [];
            if (parts.length !== 1 || !Array.isArray(parts[0]))
                return;
            const calls = [];
            (parts[0][0] || []).forEach(function (d) {
                if (d.status === "paused" && !DownloadTorrent.awaiting[d.gid])
                    calls.push(["aria2.unpause", [d.gid]]);
            });
            Downloads.batch(calls, function () {
                Downloads.refresh();
            });
        });
        DownloadGrabs.grabs.forEach(j => DownloadGrabs.resume(j.id));
    }

    function pauseAllToggle(): void {
        if (Downloads.running > 0 || Downloads.rows.some(r => r.state === "queued"))
            pauseEverything();
        else
            resumeAll();
    }

    // ---- The schedule -----------------------------------------------------------
    function nowMinutes(): int {
        const d = new Date();
        return d.getHours() * 60 + d.getMinutes();
    }

    // Every few seconds: is it time to start or stop? Only a change is acted on.
    function tick(): void {
        if (!schedOn || !Downloads.connected)
            return;
        const c = Config.downloadSchedule;
        const w = LinkParse.inWindow(nowMinutes(), LinkParse.parseTime(c.start), LinkParse.parseTime(c.stop));
        windowOpen = w;
        if (w === windowLast)
            return;
        windowLast = w;
        if (w)
            releaseHeld();
        else
            pauseEverything();
        Downloads.say(w ? "Schedule  ·  downloads running until " + c.stop : "Schedule  ·  waiting for " + c.start, false);
        DownloadSettings.save();
    }

    function setSchedule(on: bool): void {
        if (on === schedOn)
            return;
        const wasHolding = windowLast === false;
        const c = Config.downloadSchedule;
        schedOn = on;
        windowLast = null;
        if (on) {
            tick();
            Downloads.say("Schedule on  ·  " + c.start + " – " + c.stop, false);
        } else {
            windowOpen = true;
            if (wasHolding)
                releaseHeld();
            Downloads.say("Schedule off", false);
        }
        DownloadSettings.save();
    }

    // ---- When everything is finished ------------------------------------------------
    function cancelAction(): void {
        const was = actionLeft > 0;
        actionLeft = 0;
        countdown.stop();
        whenDone = "none";
        if (was)
            Downloads.say("Cancelled  ·  the computer stays on", false);
    }

    function cycleWhenDone(): void {
        if (actionLeft > 0) {
            cancelAction();
            return;
        }
        const steps = ["none", "suspend", "poweroff"];
        setWhenDone(steps[(Math.max(0, steps.indexOf(whenDone)) + 1) % steps.length]);
    }

    function setWhenDone(m: string): string {
        if (["none", "suspend", "hibernate", "poweroff"].indexOf(m) < 0)
            return "error: none, suspend, hibernate or poweroff";
        if (actionLeft > 0)
            cancelAction();
        whenDone = m;
        Downloads.say(m === "none" ? "When finished: do nothing" : "When finished: " + whenLabel(m).toLowerCase(), false);
        return "ok";
    }

    // Called with each reading. Busy then idle, with an action chosen, starts the countdown; any
    // new work cancels it. Busy means: something downloading (not just seeding), something
    // waiting its turn, a video grab at work, or work the schedule or the cap is holding back.
    // What you paused yourself is not work.
    function checkIdle(active: var, waiting: var): void {
        const busy = active.some(d => d.seeder !== "true") || waiting.some(d => d.status === "waiting") || DownloadGrabs.busy || Object.keys(held).length > 0;
        if (busy) {
            seenBusy = true;
            if (actionLeft > 0) {
                actionLeft = 0;
                countdown.stop();
                Downloads.say("New download  ·  " + whenLabel(whenDone).toLowerCase() + " cancelled", false);
            }
            return;
        }
        if (!seenBusy)
            return;
        seenBusy = false;
        if (whenDone !== "none" && actionLeft === 0) {
            actionLeft = 60;
            countdown.restart();
            Downloads.notify("Downloads finished", whenLabel(whenDone) + " in 60 seconds. Press Ctrl+W in the downloads panel to cancel.", true);
        }
    }

    function runAction(): void {
        const a = whenDone;
        whenDone = "none";
        actionLeft = 0;
        countdown.stop();
        if (a !== "none")
            Quickshell.execDetached(["systemctl", a]);
    }

    // The schedule is checked even while the panel is closed
    Timer {
        interval: 20000
        repeat: true
        running: sc.schedOn
        onTriggered: sc.tick()
    }

    Timer {
        id: countdown

        interval: 1000
        repeat: true
        onTriggered: {
            sc.actionLeft--;
            if (sc.actionLeft <= 0)
                sc.runAction();
            else if (Downloads.isOpen)
                Downloads.say(sc.whenLabel(sc.whenDone) + " in " + sc.actionLeft + " s  ·  Ctrl+W cancels", false);
        }
    }
}
