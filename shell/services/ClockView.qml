pragma Singleton
import QtQuick
import Quickshell
import qs.core

// What the clock tab shows and does: the chosen view, the alarm it is on, the readout
// for each view (ring, time, words, chips, buttons, laps) and the actions behind the
// buttons and keys. Built from Clocks and Alarms; the surface only draws it.

Singleton {
    id: root

    // 0 timer, 1 Pomodoro, 2 stopwatch, 3 alarms
    property int view: 0
    // The alarm the alarms view is on (-1: the next one to ring)
    property int selAlarm: -1
    // Ticks once a second so "rings in" stays right (only while the alarms view is up)
    property double nowMs: Date.now()

    readonly property var viewLabels: ["Timer", "Pomodoro", "Stopwatch", "Alarms"]
    readonly property var viewNames: ["timer", "pomodoro", "stopwatch", "alarms"]
    readonly property var phaseNames: ({
            "focus": "Focus",
            "short": "Short break",
            "long": "Long break"
        })
    // Chips in the Pomodoro cycle: a focus and a break, as many times as it takes to the long break
    readonly property int cycle: Config.pomodoroLongEvery * 2

    // ---- The alarm the alarms view is on -------------------------------------
    function untilMin(a): int {
        const t = new Date(nowMs);
        return (((a.min - (t.getHours() * 60 + t.getMinutes())) % 1440) + 1440) % 1440;
    }

    function clockText(min: int, withAp: bool): string {
        return Qt.formatTime(new Date(2000, 0, 1, Math.floor(min / 60), min % 60), Config.clock12h ? (withAp ? "h:mm AP" : "h:mm") : "HH:mm");
    }

    function timeText(min: int): string {
        return clockText(min, true);
    }

    // Alarm indexes in time order
    readonly property var alarmOrder: {
        const order = Alarms.alarms.map((a, i) => i);
        order.sort((a, b) => Alarms.alarms[a].min - Alarms.alarms[b].min);
        return order;
    }
    readonly property int alarmIndex: {
        if (selAlarm >= 0 && selAlarm < Alarms.alarms.length)
            return selAlarm;
        return alarmOrder.length > 0 ? alarmOrder[0] : -1;
    }
    readonly property var alarm: alarmIndex >= 0 ? Alarms.alarms[alarmIndex] : null

    // ---- What the view shows -------------------------------------------------
    readonly property real ring: view === 0 ? (Clocks.tmrTotal > 0 ? Clocks.tmrLeft / Clocks.tmrTotal : 0) : (view === 1 ? (Clocks.pomTotal > 0 ? Clocks.pomLeft / Clocks.pomTotal : 0) : (view === 2 ? (Clocks.swElapsed % 60000) / 60000 : (alarm ? untilMin(alarm) / 1440 : 0)))
    // Where the ruler's marker stands (0..1): the share of the countdown gone by, the second
    // of the minute on the stopwatch, the time of day of the alarm
    readonly property real mark: view === 0 ? (Clocks.tmrTotal > 0 ? 1 - Clocks.tmrLeft / Clocks.tmrTotal : 0) : (view === 1 ? (Clocks.pomTotal > 0 ? 1 - Clocks.pomLeft / Clocks.pomTotal : 0) : (view === 2 ? (Clocks.swElapsed % 60000) / 60000 : (alarm ? alarm.min / 1440 : 0.5)))
    readonly property string readout: view === 0 ? ClockFormat.fmt(Clocks.tmrLeft) : (view === 1 ? ClockFormat.fmt(Clocks.pomLeft) : (view === 2 ? ClockFormat.watch(Clocks.swElapsed) : (alarm ? clockText(alarm.min, false) : "--:--")))
    readonly property bool running: view === 0 ? Clocks.tmrRunning : (view === 1 ? Clocks.pomRunning : (view === 2 ? Clocks.swRunning : (alarm ? alarm.on : false)))
    readonly property bool onBreak: view === 1 && Clocks.pomPhase !== "focus"
    readonly property color tint: onBreak ? Tokens.ok : Tokens.accent
    // Something is counting, so the dial breathes (an alarm only waits)
    readonly property bool counting: (view === 0 && Clocks.tmrRunning) || (view === 1 && Clocks.pomRunning) || (view === 2 && Clocks.swRunning)
    // An alarm that is off: the dial steps back
    readonly property bool dimmed: view === 3 && (!alarm || !alarm.on)
    readonly property string words: {
        if (view === 0)
            return (Clocks.tmrRunning ? "Running" : (Clocks.tmrLeft < Clocks.tmrTotal ? "Paused" : "Ready")) + " · " + ClockFormat.length(Clocks.tmrTotal);
        if (view === 1)
            return phaseNames[Clocks.pomPhase] + (Clocks.pomRunning ? "" : " · paused");
        if (view === 2)
            return Clocks.swRunning ? "Running" : (Clocks.swElapsed > 0 ? "Stopped" : "Ready");
        if (!alarm)
            return "No alarms · press N";
        return alarm.on ? "Rings in " + ClockFormat.length(untilMin(alarm) * 60000) + (alarm.daily ? " · daily" : " · once") : "Off";
    }
    // The small word under the time, and the title and note under the dial
    readonly property string sub: {
        if (view === 0)
            return Clocks.tmrRunning ? "running" : (Clocks.tmrLeft < Clocks.tmrTotal ? "paused" : "ready");
        if (view === 1)
            return Clocks.pomRunning ? "running" : (Clocks.pomLeft < Clocks.pomTotal ? "paused" : "ready");
        if (view === 2)
            return Clocks.swRunning ? "running" : (Clocks.swElapsed > 0 ? "stopped" : "ready");
        if (!alarm)
            return "no alarms";
        return Config.clock12h ? Qt.formatTime(new Date(2000, 0, 1, Math.floor(alarm.min / 60), alarm.min % 60), "AP") : "alarm";
    }
    readonly property string title: {
        if (view === 0)
            return "Timer  ·  " + ClockFormat.length(Clocks.tmrTotal);
        if (view === 1)
            return phaseNames[Clocks.pomPhase] + (Clocks.pomPhase === "focus" ? "  ·  " + (Clocks.pomCount + 1) + " of " + Config.pomodoroLongEvery : "");
        if (view === 2)
            return "Stopwatch";
        return alarm ? "Alarm  ·  " + (alarm.on ? "on" : "off") + "  ·  " + (alarm.daily ? "every day" : "once") : "Alarms";
    }
    readonly property string note: {
        if (view === 0)
            return Clocks.tmrRunning ? "Ends at " + Qt.formatTime(new Date(Clocks.tmrEndsAt), "h:mm AP") : "Space starts it";
        if (view === 1)
            return "Next: " + phaseNames[Clocks.pomNext()].toLowerCase() + "  ·  " + Clocks.pomToday + (Clocks.pomToday === 1 ? " session" : " sessions") + " today";
        if (view === 2) {
            const l = Clocks.laps;
            const n = l.length;
            return n + (n === 1 ? " lap" : " laps") + (n > 0 ? "  ·  last " + ClockFormat.watch(l[n - 1] - (n > 1 ? l[n - 2] : 0)) : "");
        }
        if (!alarm)
            return "Add one with +";
        return alarm.on ? "Rings in " + ClockFormat.length(untilMin(alarm) * 60000) : "Space turns it on";
    }
    // The main button's label
    readonly property string mainLabel: {
        if (view === 0)
            return Clocks.tmrRunning ? "Pause" : (Clocks.tmrLeft < Clocks.tmrTotal ? "Resume" : "Start");
        if (view === 1)
            return Clocks.pomRunning ? "Pause" : (Clocks.pomLeft < Clocks.pomTotal ? "Resume" : "Start");
        if (view === 2)
            return Clocks.swRunning ? "Stop" : "Start";
        if (!alarm)
            return Alarms.alarms.length >= 8 ? "" : "Add alarm";
        return alarm.on ? "Turn off" : "Turn on";
    }
    // The timer's chips: the presets and the current length, in order
    readonly property var timerMins: {
        const mins = [];
        for (const m of Config.timerPresetsMin) {
            if (mins.indexOf(m) < 0)
                mins.push(m);
        }
        const now = Math.round(Clocks.tmrTotal / 60000);
        if (mins.indexOf(now) < 0)
            mins.push(now);
        mins.sort((a, b) => a - b);
        return mins;
    }
    // The Pomodoro chip the cycle is on right now
    readonly property int pomIndex: {
        if (Clocks.pomPhase === "focus")
            return 2 * Clocks.pomCount;
        if (Clocks.pomPhase === "long")
            return cycle - 1;
        return Math.max(1, 2 * Clocks.pomCount - 1);
    }
    readonly property string detail: view === 1 ? "Today: " + Clocks.pomToday + (Clocks.pomToday === 1 ? " session" : " sessions") : ""

    // Which chip of the Pomodoro cycle is current
    readonly property int pomCurrent: {
        const n = Config.pomodoroLongEvery;
        const inCycle = Clocks.pomCount % n;
        return Clocks.pomPhase === "long" ? 2 * n - 1 : (Clocks.pomPhase === "short" ? inCycle * 2 - 1 : inCycle * 2);
    }
    readonly property var chips: {
        if (view === 0)
            return Config.timerPresetsMin.map(m => ({
                        "text": ClockFormat.length(m * 60000),
                        "state": Clocks.tmrTotal === m * 60000 ? "on" : ""
                    }));
        if (view === 1) {
            const out = [];
            for (let i = 0; i < cycle; i++)
                out.push({
                    "text": i % 2 === 0 ? "Focus" : (i === cycle - 1 ? "Long" : "Short"),
                    "state": i === pomCurrent ? "on" : (i < pomCurrent ? "done" : "")
                });
            return out;
        }
        if (view === 3)
            return Alarms.alarms.map((a, i) => ({
                        "text": timeText(a.min),
                        "state": i === alarmIndex ? "on" : (a.on ? "" : "off")
                    })).concat(Alarms.alarms.length < 8 ? [
                {
                    "text": "+",
                    "state": ""
                }
            ] : []);
        return [];
    }
    readonly property var buttons: {
        const go = {
            "id": "go",
            "text": view === 3 ? (running ? "Turn off" : "Turn on") : (running ? (view === 2 ? "Stop" : "Pause") : "Start"),
            "active": true
        };
        if (view === 0)
            return [go, {
                    "id": "reset",
                    "text": "Reset"
                }, {
                    "id": "minus",
                    "text": "− 1 min"
                }, {
                    "id": "plus",
                    "text": "+ 1 min"
                }];
        if (view === 1)
            return [go, {
                    "id": "reset",
                    "text": "Reset"
                }, {
                    "id": "skip",
                    "text": "Skip"
                }];
        if (view === 2)
            return [go].concat(Clocks.swRunning ? [
                {
                    "id": "lap",
                    "text": "Lap"
                }
            ] : [], [
                {
                    "id": "reset",
                    "text": "Reset"
                }
            ]);
        return alarm ? [go, {
                "id": "daily",
                "text": "Daily",
                "active": alarm.daily
            }, {
                "id": "minus",
                "text": "− 5 min"
            }, {
                "id": "plus",
                "text": "+ 5 min"
            }, {
                "id": "delete",
                "text": "Delete",
                "critical": true
            }] : [];
    }
    // The last three laps, newest first: the split since the one before, and the total
    readonly property var lapRows: {
        const l = Clocks.laps;
        const out = [];
        for (let i = l.length - 1; i >= 0 && out.length < 3; i--)
            out.push({
                "n": i + 1,
                "split": l[i] - (i > 0 ? l[i - 1] : 0),
                "total": l[i]
            });
        return out;
    }

    // ---- Doing things --------------------------------------------------------
    function setView(v: int): void {
        view = v;
    }

    function phaseOf(i: int): string {
        return i % 2 === 0 ? "focus" : (i === cycle - 1 ? "long" : "short");
    }

    function pickChip(i: int): void {
        if (view === 0) {
            const was = Clocks.tmrRunning;
            Clocks.tmrSet(Config.timerPresetsMin[i] * 60000);
            if (was)
                Clocks.tmrStart();
        } else if (view === 1) {
            Clocks.pomSetPhase(phaseOf(i));
        } else if (view === 3) {
            if (i >= Alarms.alarms.length)
                addAlarm();
            else
                selAlarm = i;
        }
    }

    // Move one chip along (timer lengths, Pomodoro phases, alarms)
    function stepChip(dir: int): void {
        if (view === 0) {
            if (Clocks.tmrRunning)
                return;
            const at = timerMins.indexOf(Math.round(Clocks.tmrTotal / 60000));
            const next = timerMins[Math.max(0, Math.min(timerMins.length - 1, at + dir))];
            if (next !== undefined)
                pickTimer(next);
        } else if (view === 1) {
            switchPhase(Math.max(0, Math.min(cycle - 1, pomIndex + dir)));
        } else if (view === 3) {
            const at = alarmOrder.indexOf(alarmIndex);
            if (at >= 0)
                selAlarm = alarmOrder[Math.max(0, Math.min(alarmOrder.length - 1, at + dir))];
        }
    }

    function pickTimer(min: int): void {
        const was = Clocks.tmrRunning;
        Clocks.tmrSet(min * 60000);
        if (was)
            Clocks.tmrStart();
    }

    // Choose a Pomodoro chip: stopped, on that phase of the cycle
    function switchPhase(i: int): void {
        const ph = phaseOf(i);
        Clocks.pomCount = ph === "focus" ? i / 2 : (ph === "long" ? 0 : (i + 1) / 2);
        Clocks.pomSetPhase(ph);
    }

    function activate(): void {
        if (view === 0)
            Clocks.tmrToggle();
        else if (view === 1)
            Clocks.pomToggle();
        else if (view === 2)
            Clocks.swToggle();
        else if (alarmIndex >= 0)
            Alarms.toggle(alarmIndex);
        else
            addAlarm();
    }

    function reset(): void {
        if (view === 0)
            Clocks.tmrReset();
        else if (view === 1)
            Clocks.pomReset();
        else if (view === 2)
            Clocks.swReset();
    }

    function adjust(dir: int, big: bool): void {
        if (view === 0) {
            if (!Clocks.tmrRunning)
                Clocks.tmrAdjust(dir * (big ? 5 : 1) * 60000);
        } else if (view === 3 && alarm)
            Alarms.setMinute(alarmIndex, alarm.min + dir * (big ? 60 : 5));
    }

    function addAlarm(): void {
        const t = new Date(Date.now() + 3600000);
        const i = Alarms.add(t.getHours() * 60 + t.getMinutes(), "");
        if (i >= 0)
            selAlarm = i;
        view = 3;
    }

    function press(id: string): void {
        if (id === "go")
            activate();
        else if (id === "reset")
            reset();
        else if (id === "skip")
            Clocks.pomSkip();
        else if (id === "lap")
            Clocks.swLap();
        else if (id === "daily")
            Alarms.change(alarmIndex, {
                "daily": !alarm.daily
            });
        else if (id === "minus")
            adjust(-1, false);
        else if (id === "plus")
            adjust(1, false);
        else if (id === "delete") {
            Alarms.remove(alarmIndex);
            selAlarm = -1;
        }
    }

    // Called when the tab opens: the view of whatever is running, then the one asked for
    function openOn(): void {
        view = Clocks.pomRunning ? 1 : (Clocks.tmrRunning ? 0 : (Clocks.swRunning ? 2 : view));
        showHinted();
    }

    // The view that was asked for (by IPC), else leave it
    function showHinted(): void {
        const asked = viewNames.indexOf(SurfaceState.hint);
        if (asked >= 0)
            view = asked;
        SurfaceState.hint = "";
    }

    Timer {
        interval: 1000
        repeat: true
        running: root.view === 3 && SurfaceState.current === "clock"
        onTriggered: root.nowMs = Date.now()
    }
}
