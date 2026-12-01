pragma Singleton
import QtQuick
import Quickshell

// Rings when a timer, a Pomodoro phase or an alarm ends: a notification and a
// sound. A shell with Config.clockRings off stays silent, so that when two
// shells run (old and new) only one of them rings.

Singleton {
    function ring(title: string, body: string): void {
        if (!Config.clockRings)
            return;
        Quickshell.execDetached(["notify-send", "-a", "Clock", "-u", "critical", "-i", "alarm-clock", title, body]);
        if (Config.clockSound.length > 0)
            Quickshell.execDetached(Array.prototype.slice.call(Config.clockSound));
    }
}
