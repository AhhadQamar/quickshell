// Caps Lock and Num Lock, read from the keyboard's LEDs under /sys/class/leds (the
// compositor does not announce them). The file is read four times a second, which costs
// nothing; nothing is polled if the machine has no such LEDs. The first reading is the
// starting state, not a change. `toggled("caps" or "num")` fires on every real change.

pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: root

    property bool capsOn: false
    property bool numOn: false

    signal toggled(string which)

    // The first keyboard LED found for each; the compositor lights them all alike
    property string capsPath: ""
    property string numPath: ""
    property bool capsKnown: false
    property bool numKnown: false

    function ledRead(which: string, raw: string): void {
        const on = raw !== "" && raw !== "0";
        if (which === "caps") {
            if (!capsKnown) {
                capsKnown = true;
                capsOn = on;
            } else if (on !== capsOn) {
                capsOn = on;
                toggled("caps");
            }
        } else {
            if (!numKnown) {
                numKnown = true;
                numOn = on;
            } else if (on !== numOn) {
                numOn = on;
                toggled("num");
            }
        }
    }

    // Find the LEDs once. Nothing else runs if there are none.
    Process {
        running: true
        command: ["bash", "-c", "ls -d /sys/class/leds/*::capslock /sys/class/leds/*::numlock 2>/dev/null"]

        stdout: StdioCollector {
            onStreamFinished: {
                for (const line of text.split("\n")) {
                    const f = line.trim();
                    if (f.endsWith("::capslock") && root.capsPath === "")
                        root.capsPath = f + "/brightness";
                    else if (f.endsWith("::numlock") && root.numPath === "")
                        root.numPath = f + "/brightness";
                }
            }
        }
    }

    FileView {
        id: capsFile

        path: root.capsPath
        onLoaded: root.ledRead("caps", capsFile.text().trim())
    }

    FileView {
        id: numFile

        path: root.numPath
        onLoaded: root.ledRead("num", numFile.text().trim())
    }

    // The kernel does not announce an LED changing, so look every so often
    Timer {
        interval: 250
        repeat: true
        running: root.capsPath !== "" || root.numPath !== ""
        onTriggered: {
            if (root.capsPath !== "")
                capsFile.reload();
            if (root.numPath !== "")
                numFile.reload();
        }
    }
}
