pragma Singleton
import QtQuick
import Quickshell

// The alarms: up to eight, each a minute of the day. Clocks keeps them in the
// state file (it reads `alarms`, and calls load() when it restores); this file
// rings them and never refers to Clocks, so the two do not depend on each other
// in a circle. `changed` tells Clocks to save.
//
// Alarms hang on a minute-aligned SystemClock that is off when no alarm is on.
// It also catches up on alarms that fell inside a suspend (up to 15 minutes).

Singleton {
    id: root

    // [{ min: minute of the day, label, on, daily }]
    property var alarms: []
    property double lastCheck: 0
    readonly property bool anyOn: alarms.some(a => a.on)

    signal changed

    // Replace the list with what the state file holds, whatever it holds
    function load(list: var): void {
        alarms = (Array.isArray(list) ? list.slice(0, 8) : []).map(a => ({
                    "min": Math.max(0, Math.min(1439, Number(a.min) || 0)),
                    "label": String(a.label || ""),
                    "on": a.on === true,
                    "daily": a.daily === true
                }));
        lastCheck = Math.floor(Date.now() / 60000);
    }

    function add(min: int, label: string): int {
        if (alarms.length >= 8)
            return -1;
        alarms = alarms.concat([{
                "min": ((min % 1440) + 1440) % 1440,
                "label": label || "",
                "on": true,
                "daily": false
            }]);
        changed();
        return alarms.length - 1;
    }

    function change(i: int, patch: var): void {
        if (i < 0 || i >= alarms.length)
            return;
        const next = alarms.slice();
        next[i] = Object.assign({}, next[i], patch);
        alarms = next;
        changed();
    }

    function toggle(i: int): void {
        if (i >= 0 && i < alarms.length)
            change(i, {
                "on": !alarms[i].on
            });
    }

    function setMinute(i: int, min: real): void {
        change(i, {
            "min": ((Math.round(min) % 1440) + 1440) % 1440
        });
    }

    function remove(i: int): void {
        if (i < 0 || i >= alarms.length)
            return;
        alarms = alarms.filter((_, k) => k !== i);
        changed();
    }

    // Ring every alarm whose minute has come since the last look
    function check(): void {
        if (!Config.clockRings)
            return;
        const stamp = Math.floor(Date.now() / 60000);
        const last = lastCheck > 0 && stamp - lastCheck <= 15 ? lastCheck : stamp - 1;
        lastCheck = stamp;
        let touched = false;
        const next = alarms.slice();
        for (let i = 0; i < next.length; i++) {
            const a = next[i];
            if (!a.on)
                continue;
            for (let s = last + 1; s <= stamp; s++) {
                const d = new Date(s * 60000);
                if (d.getHours() * 60 + d.getMinutes() === a.min) {
                    Ringer.ring(a.label !== "" ? a.label : "Alarm", ClockFormat.day(a.min));
                    if (!a.daily) {
                        next[i] = Object.assign({}, a, {
                            "on": false
                        });
                        touched = true;
                    }
                    break;
                }
            }
        }
        if (touched) {
            alarms = next;
            changed();
        }
    }

    // When the first alarm is switched on, start looking from now, or an alarm
    // set for a minute that already passed would ring at once.
    onAnyOnChanged: {
        if (anyOn)
            lastCheck = Math.floor(Date.now() / 60000);
    }

    SystemClock {
        precision: SystemClock.Minutes
        enabled: root.anyOn
        onDateChanged: root.check()
    }
}
