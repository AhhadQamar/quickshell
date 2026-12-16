pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Clocks backend: a Pomodoro, a countdown timer and a stopwatch, plus the state
// file that the alarms (Alarms.qml) share. The interface will live in a surface;
// this file only keeps state.
//
// Everything counts against absolute times (a countdown stores when it ends, a
// stopwatch when it started), so nothing drifts, a suspend does not stop it, and
// a reload of the shell picks up where it was: the state is written to
// ~/.local/state/quickshell/clock.json after every change (not every tick). The
// other instance writes the same file, and this one re-reads it when it changes, so
// both show the same countdown (see Config.clockRings for who rings).
//
// Nothing polls while idle. The tick only runs while a countdown is running
// (once a second, so the bar can show the time left), or while a surface
// watches a running stopwatch (ten times a second).

Singleton {
    id: root

    readonly property string statePath: (Quickshell.env("XDG_STATE_HOME") || Quickshell.env("HOME") + "/.local/state") + "/quickshell/clock.json"

    // Milliseconds since the epoch, refreshed by the tick. Every "left" and
    // "elapsed" below is computed from it.
    property double now: Date.now()
    // How many surfaces watch the clocks; any watcher wants smooth numbers
    property int watchers: 0
    readonly property bool fast: watchers > 0

    // ---- Pomodoro -------------------------------------------------------
    // "focus", "short" or "long"
    property string pomPhase: "focus"
    // Focus sessions finished in the current cycle (0 .. longEvery - 1)
    property int pomCount: 0
    // Focus sessions finished today
    property int pomToday: 0
    property string pomDay: ""
    property bool pomRunning: false
    property double pomEndsAt: 0
    // What is left while it is not running
    property double pomPaused: Config.pomodoroFocusMin * 60000

    readonly property double pomTotal: phaseMs(pomPhase)
    readonly property double pomLeft: pomRunning ? Math.max(0, pomEndsAt - now) : pomPaused

    // ---- Timer ----------------------------------------------------------
    // The length that is set, and what is left while paused
    property double tmrTotal: Config.timerDefaultMin * 60000
    property bool tmrRunning: false
    property double tmrEndsAt: 0
    property double tmrPaused: Config.timerDefaultMin * 60000

    readonly property double tmrLeft: tmrRunning ? Math.max(0, tmrEndsAt - now) : tmrPaused

    // ---- Stopwatch ------------------------------------------------------
    property bool swRunning: false
    property double swStartedAt: 0
    // Time gathered before the current run
    property double swBase: 0
    // Lap marks as totals in ms, oldest first
    property var laps: []

    readonly property double swElapsed: swRunning ? swBase + Math.max(0, now - swStartedAt) : swBase

    // ---- What the bar shows ---------------------------------------------
    // Time left on whichever countdown is running (the Pomodoro first), or ""
    readonly property string badge: pomRunning ? ClockFormat.fmt(pomLeft) : (tmrRunning ? ClockFormat.fmt(tmrLeft) : "")
    readonly property bool busy: pomRunning || tmrRunning || swRunning

    // ---- Helpers --------------------------------------------------------
    function phaseMs(p: string): real {
        if (p === "short")
            return Config.pomodoroShortMin * 60000;
        if (p === "long")
            return Config.pomodoroLongMin * 60000;
        return Config.pomodoroFocusMin * 60000;
    }

    function fresh(): void {
        now = Date.now();
    }

    function today(): string {
        return Qt.formatDate(new Date(), "yyyy-MM-dd");
    }

    // ---- Pomodoro -------------------------------------------------------
    function pomStart(): void {
        fresh();
        if (pomRunning)
            return;
        pomEndsAt = now + (pomPaused > 0 ? pomPaused : pomTotal);
        pomRunning = true;
        save();
    }

    function pomPause(): void {
        fresh();
        if (!pomRunning)
            return;
        pomPaused = Math.max(0, pomEndsAt - now);
        pomRunning = false;
        save();
    }

    function pomToggle(): void {
        if (pomRunning)
            pomPause();
        else
            pomStart();
    }

    // Back to the full length of this phase, stopped
    function pomReset(): void {
        pomRunning = false;
        pomPaused = pomTotal;
        save();
    }

    // Switch phase by hand (stops the clock)
    function pomSetPhase(p: string): void {
        pomRunning = false;
        pomPhase = p;
        pomPaused = phaseMs(p);
        save();
    }

    // The phase that follows the current one
    function pomNext(): string {
        if (pomPhase === "focus")
            return (pomCount + 1) % Config.pomodoroLongEvery === 0 ? "long" : "short";
        return "focus";
    }

    // Move on to the next phase, counting a finished focus session
    function pomAdvance(finished: bool): void {
        const day = today();
        if (pomDay !== day) {
            pomDay = day;
            pomToday = 0;
        }
        const next = pomNext();
        if (pomPhase === "focus") {
            if (finished)
                pomToday += 1;
            pomCount = (pomCount + 1) % Config.pomodoroLongEvery;
        } else if (pomPhase === "long") {
            pomCount = 0;
        }
        pomPhase = next;
        pomPaused = phaseMs(next);
        pomRunning = finished && Config.pomodoroAutoStart;
        if (pomRunning)
            pomEndsAt = Date.now() + pomPaused;
        save();
    }

    function pomSkip(): void {
        pomAdvance(false);
    }

    function pomFinish(): void {
        const was = pomPhase;
        pomAdvance(true);
        if (was === "focus")
            Ringer.ring("Focus session done", pomPhase === "long" ? "Time for a long break (" + Config.pomodoroLongMin + " min)." : "Time for a short break (" + Config.pomodoroShortMin + " min).");
        else
            Ringer.ring("Break is over", "Ready for the next focus session (" + Config.pomodoroFocusMin + " min).");
    }

    // ---- Focus mode -----------------------------------------------------
    // While a Pomodoro focus session runs, notification toasts are held back.
    // Do not disturb ends with the session, whether it finishes, is paused,
    // reset or skipped. If it was already on when the session started, it is
    // yours and is left alone.
    property bool focusDnd: false
    readonly property bool focusing: pomRunning && pomPhase === "focus"

    function syncFocus(): void {
        if (!Config.focusSilencesNotifications || !Config.clockRings)
            return;
        if (focusing) {
            if (!NotificationServer.doNotDisturb) {
                NotificationServer.doNotDisturb = true;
                focusDnd = true;
            }
            if (focusDnd)
                NotificationServer.dndUntil = pomEndsAt;
        } else if (focusDnd) {
            NotificationServer.doNotDisturb = false;
            NotificationServer.dndUntil = 0;
            focusDnd = false;
        }
    }

    onFocusingChanged: syncFocus()

    // ---- Timer ----------------------------------------------------------
    function tmrStart(): void {
        fresh();
        if (tmrRunning)
            return;
        if (tmrPaused <= 0)
            tmrPaused = tmrTotal;
        tmrEndsAt = now + tmrPaused;
        tmrRunning = true;
        save();
    }

    function tmrPause(): void {
        fresh();
        if (!tmrRunning)
            return;
        tmrPaused = Math.max(0, tmrEndsAt - now);
        tmrRunning = false;
        save();
    }

    function tmrToggle(): void {
        if (tmrRunning)
            tmrPause();
        else
            tmrStart();
    }

    function tmrReset(): void {
        tmrRunning = false;
        tmrPaused = tmrTotal;
        save();
    }

    // Set the length (stops the timer): from one minute to a day
    function tmrSet(ms: real): void {
        tmrRunning = false;
        tmrTotal = Math.max(60000, Math.min(86400000, Math.round(ms / 60000) * 60000));
        tmrPaused = tmrTotal;
        save();
    }

    // Change the length by a step while it is not running
    function tmrAdjust(deltaMs: real): void {
        if (!tmrRunning)
            tmrSet(tmrTotal + deltaMs);
    }

    function tmrFinish(): void {
        tmrRunning = false;
        tmrPaused = tmrTotal;
        save();
        Ringer.ring("Timer finished", ClockFormat.length(tmrTotal) + " are up.");
    }

    // ---- Stopwatch ------------------------------------------------------
    function swToggle(): void {
        fresh();
        if (swRunning) {
            swBase = swElapsed;
            swRunning = false;
        } else {
            swStartedAt = now;
            swRunning = true;
        }
        save();
    }

    function swLap(): void {
        fresh();
        if (!swRunning)
            return;
        laps = laps.concat([swElapsed]);
        save();
    }

    function swReset(): void {
        swRunning = false;
        swBase = 0;
        laps = [];
        save();
    }

    function swRemoveLap(i: int): void {
        if (i < 0 || i >= laps.length)
            return;
        laps = laps.filter((_, k) => k !== i);
        save();
    }

    // ---- Countdowns -----------------------------------------------------
    function check(): void {
        const t = Date.now();
        now = t;
        // A mirroring shell only watches: the shell that rings moves things on
        if (!Config.clockRings)
            return;
        if (pomRunning && t >= pomEndsAt)
            pomFinish();
        if (tmrRunning && t >= tmrEndsAt)
            tmrFinish();
    }

    // A surface tells us when it opens (true) and closes (false)
    function watch(open: bool): void {
        watchers = Math.max(0, watchers + (open ? 1 : -1));
        fresh();
    }

    Timer {
        interval: root.fast ? 100 : 1000
        repeat: true
        running: root.pomRunning || root.tmrRunning || (root.swRunning && root.fast)
        onTriggered: root.check()
    }

    // An alarm that was added, changed or rung is saved with the rest
    Connections {
        target: Alarms

        function onChanged(): void {
            root.save();
        }
    }

    // ---- Saving and loading ---------------------------------------------
    property bool loaded: false
    property bool saveAgain: false
    // The last text this shell wrote, so its own write is not read back
    property string lastWritten: ""

    function save(): void {
        if (loaded)
            saveDelay.restart();
    }

    function snapshot(): string {
        return JSON.stringify({
            "pomPhase": pomPhase,
            "pomCount": pomCount,
            "pomToday": pomToday,
            "pomDay": pomDay,
            "pomRunning": pomRunning,
            "pomEndsAt": pomEndsAt,
            "pomPaused": pomPaused,
            "tmrTotal": tmrTotal,
            "tmrRunning": tmrRunning,
            "tmrEndsAt": tmrEndsAt,
            "tmrPaused": tmrPaused,
            "swRunning": swRunning,
            "swStartedAt": swStartedAt,
            "swBase": swBase,
            "laps": laps,
            "alarms": Alarms.alarms
        });
    }

    function restore(text: string): void {
        try {
            const s = JSON.parse(text);
            if (s.pomPhase === "focus" || s.pomPhase === "short" || s.pomPhase === "long")
                pomPhase = s.pomPhase;
            pomCount = Math.max(0, Math.min(Config.pomodoroLongEvery - 1, Number(s.pomCount) || 0));
            pomDay = String(s.pomDay || "");
            pomToday = pomDay === today() ? Number(s.pomToday) || 0 : 0;
            pomEndsAt = Number(s.pomEndsAt) || 0;
            pomPaused = Number(s.pomPaused) || phaseMs(pomPhase);
            pomRunning = s.pomRunning === true && pomEndsAt > 0;
            tmrTotal = Number(s.tmrTotal) || tmrTotal;
            tmrEndsAt = Number(s.tmrEndsAt) || 0;
            tmrPaused = Number(s.tmrPaused) || tmrTotal;
            tmrRunning = s.tmrRunning === true && tmrEndsAt > 0;
            swStartedAt = Number(s.swStartedAt) || 0;
            swBase = Number(s.swBase) || 0;
            swRunning = s.swRunning === true && swStartedAt > 0;
            laps = Array.isArray(s.laps) ? s.laps.map(Number) : [];
            Alarms.load(s.alarms);
        } catch (e) {
            console.warn("Clocks: could not read " + statePath + ": " + e);
        }
        finishLoading();
    }

    function finishLoading(): void {
        fresh();
        if (loaded)
            return;
        loaded = true;
        // Something may have run out while the shell was not running: ring once
        check();
    }

    FileView {
        id: stateFile

        path: root.statePath
        watchChanges: true
        onFileChanged: reload()
        onLoaded: {
            const t = stateFile.text();
            if (t !== root.lastWritten)
                root.restore(t);
        }
        onLoadFailed: root.finishLoading()
    }

    Timer {
        id: saveDelay

        interval: 300
        onTriggered: {
            if (writer.running) {
                root.saveAgain = true;
                return;
            }
            root.lastWritten = root.snapshot();
            writer.command = ["sh", "-c", 'mkdir -p "$(dirname "$2")" && printf "%s" "$1" > "$2.tmp" && mv -f "$2.tmp" "$2"', "sh", root.lastWritten, root.statePath];
            writer.running = true;
        }
    }

    Process {
        id: writer

        stderr: StdioCollector {
            onStreamFinished: if (text.trim() !== "")
                console.warn("Clocks: saving failed: " + text.trim())
        }

        onRunningChanged: {
            if (!running && root.saveAgain) {
                root.saveAgain = false;
                saveDelay.restart();
            }
        }
    }
}
