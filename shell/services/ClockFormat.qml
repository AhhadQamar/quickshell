pragma Singleton
import QtQuick
import Quickshell

// How the clocks write times and lengths (used by Clocks and the clock surface).

Singleton {
    function pad(n: int): string {
        return n < 10 ? "0" + n : String(n);
    }

    // 1:05 or 1:02:03, rounded up so it reads 0:00 only when it is done
    function fmt(ms: real): string {
        const total = Math.max(0, Math.ceil(ms / 1000));
        const h = Math.floor(total / 3600);
        const m = Math.floor((total % 3600) / 60);
        const s = total % 60;
        return h > 0 ? h + ":" + pad(m) + ":" + pad(s) : m + ":" + pad(s);
    }

    // A stopwatch reading: 1:05.3 or 1:02:03.4 (rounded down)
    function watch(ms: real): string {
        const t = Math.max(0, Math.floor(ms / 100));
        const total = Math.floor(t / 10);
        const h = Math.floor(total / 3600);
        const m = Math.floor((total % 3600) / 60);
        return (h > 0 ? h + ":" + pad(m) : String(m)) + ":" + pad(total % 60) + "." + (t % 10);
    }

    // "25 min", "1 h 30 min"
    function length(ms: real): string {
        const m = Math.round(ms / 60000);
        if (m < 60)
            return m + " min";
        const h = Math.floor(m / 60);
        return m % 60 === 0 ? h + " h" : h + " h " + (m % 60) + " min";
    }

    // Minute of the day as "7:30 AM"
    function day(min: int): string {
        return Qt.formatTime(new Date(2000, 0, 1, Math.floor(min / 60), min % 60), "h:mm AP");
    }
}
