pragma Singleton
import QtQuick
import Quickshell

// How much of each toast's time is left, 1..0. A card is rebuilt when the toasts move
// between the bar and the floating stack (a panel opens or closes); its clock is not.
Singleton {
    id: root

    // key -> { time, left }. Changed in place: read once by a new card, not watched
    readonly property var clocks: ({})

    // An entry whose content was replaced has a new time, and starts again
    function left(e): real {
        const c = clocks[e.key];
        return c && c.time === e.time ? c.left : 1;
    }

    function keep(e, value: real): void {
        clocks[e.key] = {
            "time": e.time,
            "left": value
        };
    }
}
