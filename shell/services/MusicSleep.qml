pragma Singleton
import QtQuick
import Quickshell

// The music sleep timer: off, 15, 30 or 60 minutes. The music fades over the last twelve
// seconds, then pauses, and the volume is given back for the next time.

Singleton {
    id: root

    // Minutes asked for (0 = off), when it ends, seconds left, and the volume to give back
    property int minutes: 0
    property double endsAt: 0
    property int secondsLeft: 0
    property int savedVolume: -1

    function set(min: int): void {
        if (savedVolume >= 0) {
            Music.setVolume(savedVolume);
            savedVolume = -1;
        }
        minutes = min;
        endsAt = min > 0 ? Date.now() + min * 60000 : 0;
        secondsLeft = min * 60;
    }

    function cycle(): void {
        set(minutes === 0 ? 15 : (minutes === 15 ? 30 : (minutes === 30 ? 60 : 0)));
    }

    // "14:32", for the header
    function leftText(): string {
        return Music.fmt(secondsLeft);
    }

    Timer {
        interval: 1000
        repeat: true
        running: root.endsAt > 0
        onTriggered: {
            root.secondsLeft = Math.max(0, Math.round((root.endsAt - Date.now()) / 1000));
            if (root.secondsLeft <= 12 && root.secondsLeft > 0 && Music.playing) {
                if (root.savedVolume < 0)
                    root.savedVolume = Music.volume;
                Music.setVolume(root.savedVolume * root.secondsLeft / 12);
            } else if (root.secondsLeft === 0) {
                if (Music.playing)
                    Music.send(["set_property", "pause", true]);
                if (root.savedVolume >= 0)
                    Music.setVolume(root.savedVolume);
                root.savedVolume = -1;
                root.minutes = 0;
                root.endsAt = 0;
            }
        }
    }
}
