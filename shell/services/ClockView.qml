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

    function timeText(min: int): string {
        return Qt.formatTime(new Date(2000, 0, 1, Math.floor(min / 60), min % 60), Config.clock12h ? "h:mm AP" : "HH:mm");
    }

    readonly property int alarmIndex: {
        const list = Alarms.alarms;
        if (selAlarm >= 0 && selAlarm < list.length)
            return selAlarm;
        // Else the next one to ring; else the earliest in the day
        let best = -1;
        let wait = 99999;
        for (let i = 0; i < list.length; i++) {
            if (list[i].on && untilMin(list[i]) < wait) {
                best = i;
                wait = untilMin(list[i]);
            }
        }
        if (best >= 0)
            return best;
        for (let i = 0; i < list.length; i++) {
            if (best < 0 || list[i].min < list[best].min)
                best = i;
        }
        return best;
    }
    readonly property var alarm: alarmIndex >= 0 ? Alarms.alarms[alarmIndex] : null

    // ---- What the view shows -------------------------------------------------
    readonly property real ring: view === 0 ? (Clocks.tmrTotal > 0 ? Clocks.tmrLeft / Clocks.tmrTotal : 0) : (view === 1 ? (Clocks.pomTotal > 0 ? Clocks.pomLeft / Clocks.pomTotal : 0) : (view === 2 ? (Clocks.swElapsed % 60000) / 60000 : (alarm && alarm.on ? Math.min(1, untilMin(alarm) / 720) : 0)))
    // Where the ruler's marker stands (0..1): the share of the countdown gone by, the second
    // of the minute on the stopwatch, the time of day of the alarm
    readonly property real mark: view === 0 ? (Clocks.tmrTotal > 0 ? 1 - Clocks.tmrLeft / Clocks.tmrTotal : 0) : (view === 1 ? (Clocks.pomTotal > 0 ? 1 - Clocks.pomLeft / Clocks.pomTotal : 0) : (view === 2 ? (Clocks.swElapsed % 60000) / 60000 : (alarm ? alarm.min / 1440 : 0.5)))
    readonly property string readout: view === 0 ? ClockFormat.fmt(Clocks.tmrLeft) : (view === 1 ? ClockFormat.fmt(Clocks.pomLeft) : (view === 2 ? ClockFormat.watch(Clocks.swElapsed) : (alarm ? timeText(alarm.min) : "--:--")))
    readonly property bool running: view === 0 ? Clocks.tmrRunning : (view === 1 ? Clocks.pomRunning : (view === 2 ? Clocks.swRunning : (alarm ? alarm.on : false)))
    readonly property color tint: view === 1 && Clocks.pomPhase !== "focus" ? Tokens.ok : (view === 3 && !(alarm && alarm.on) ? Tokens.dim : Tokens.accent)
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

    function stepChip(dir: int): void {
        const n = chips.length;
        if (n === 0)
            return;
        let cur = 0;
        for (let i = 0; i < n; i++) {
            if (chips[i].state === "on")
                cur = i;
        }
        pickChip((cur + dir + n) % n);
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
        if (view === 0)
            Clocks.tmrAdjust(dir * (big ? 5 : 1) * 60000);
        else if (view === 3 && alarm)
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
