// The screenshot tool: the screen freezes and dims, you pick what to capture, and a stage rises from the
// bottom edge with the same fine ruler, glass discs and accent underline as the launcher's dial.
// This file is the mechanics: the window, the processes (hyprctl for the windows, grim for the picture),
// the timers and the animations. What it is set to is components/ShotState (`shot`); the look is
// the Shot* parts in components/.
//
// The three things you can capture are three discs on the dial: Region (drag an area, then move it or pull
// its handles), Window (point at one and click) and Screen (the whole monitor). Under the dial: where it
// goes (Copy to the clipboard, Save to a file, or both) and Capture.
//
//   qs ipc call screenshot toggle | open | close
//   qs ipc call screenshot show window           open on a mode (region | window | screen)
//   qs ipc call screenshot showTo region copy    ...and set where it goes (copy | save | both)
//
// Keys: tab / shift+tab (or the arrows, h / l) turn the dial, 1 to 3 jump, c copy, s save, ctrl+arrows nudge
//       the region (+shift = 10px), enter capture, esc close.
// Mouse: region: drag to select, drag inside to move, drag a handle to resize, double-click or Enter to
//       capture. window / screen: click to capture. Right click clears the selection (or closes).
//
// How it captures: the freeze is a ScreencopyView, so you pick on a still picture. When you confirm, the
// panel hides itself first and `grim` then takes the picture of the live screen (it would otherwise be in the
// shot), so the file holds what is on screen at that moment, at full resolution.
// Needs `grim` and `wl-copy` (wl-clipboard). The folder for saved files is Config.screenshotDir.
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import qs.core
import qs.components
import qs.services

PanelWindow {
    id: win

    // Runs as: sh -c <script> sh <geometry> <copy 1|0> <folder or empty> <stamp>
    // Everything is an argument, never pasted into the script. Prints the file
    // it ends up with (the saved one, or the scratch copy when nothing is saved).
    readonly property var grabLines: ['sleep 0.15', 'geo="$1"; copy="$2"; dir="$3"; stamp="$4"', 'tmp="${XDG_RUNTIME_DIR:-/tmp}/qs-screenshot.png"', 'level=0; [ -n "$dir" ] && level=6', 'grim -l "$level" -g "$geo" "$tmp" || exit 1', 'f="$tmp"', 'if [ -n "$dir" ]; then', '  mkdir -p "$dir" || exit 1', '  f="$dir/Screenshot $stamp.png"', '  cp -- "$tmp" "$f" || exit 1', 'fi', 'if [ "$copy" = 1 ]; then wl-copy --type image/png < "$tmp" || exit 1; fi', 'printf "%s" "$f"']

    // Everything the tool is set to and everything it is doing
    ShotState {
        id: shot

        viewW: win.width
        viewH: win.height
        saveDir: Config.screenshotDir
        homeScreen: win.focusScreen()
        onOpened: {
            // One thing at a time: whatever panel is open on the bar goes
            SurfaceState.close();
            if (!lister.running)
                lister.running = true;
            focusTimer.restart();
        }
        onArrived: {
            keys.forceActiveFocus();
            closeAnim.stop();
            openAnim.restart();
            scanAnim.restart();
        }
        onLeaving: {
            openAnim.stop();
            closeAnim.restart();
        }
        onHideRequested: hideTimer.restart()
        onLockPulse: lockAnim.restart()
        onSwapPulse: swapAnim.restart()
        onGuidePulse: guideAnim.restart()
        onSnapPulse: snapAnim.restart()
    }

    // The screen that has focus (the first one when that is not known)
    function focusScreen() {
        const name = SurfaceState.focusedScreen;
        for (let i = 0; i < Quickshell.screens.length; i++) {
            if (Quickshell.screens[i].name === name)
                return Quickshell.screens[i];
        }
        return Quickshell.screens[0];
    }

    // The picture is taken: close the window at once and let grim run
    function finishCapture(): void {
        shot.isOpen = false;
        shot.revealed = false;
        openAnim.stop();
        closeAnim.stop();
        shot.reveal = 0;
        grabber.command = ["sh", "-c", grabLines.join("\n"), "sh", shot.pendingGeo, shot.lastCopy ? "1" : "0", shot.lastSave ? shot.saveDir : "", Qt.formatDateTime(new Date(), "yyyy-MM-dd HHmmss")];
        grabber.running = true;
    }

    function done(path: string): void {
        if (!shot.notifyOnDone)
            return;
        const title = shot.lastSave && shot.lastCopy ? "Screenshot saved and copied" : (shot.lastSave ? "Screenshot saved" : "Screenshot copied");
        const body = shot.lastSave ? path.split("/").pop().replace(/\.png$/, "") : "On the clipboard";
        Quickshell.execDetached(["notify-send", "-a", "Screenshot", "-i", path, title, body]);
    }

    function failed(): void {
        Quickshell.execDetached(["notify-send", "-a", "Screenshot", "-u", "critical", "-i", "dialog-error", "Screenshot failed", "grim or wl-copy did not run. Are both installed?"]);
    }

    // Covers the whole screen, bar included (ExclusionMode.Ignore), with the keyboard to itself while it is open
    visible: shot.shown
    color: "transparent"
    screen: shot.targetScreen
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "qs-screenshot"
    WlrLayershell.keyboardFocus: shot.isOpen ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

    anchors {
        top: true
        bottom: true
        left: true
        right: true
    }

    IpcHandler {
        function toggle(): void {
            shot.toggle();
        }

        function open(): void {
            shot.open("", "");
        }

        function show(which: string): void {
            shot.open(which, "");
        }

        function showTo(which: string, dest: string): void {
            shot.open(which, dest);
        }

        function close(): void {
            shot.close();
        }

        target: "screenshot"
    }

    Process {
        id: lister

        command: ["sh", "-c", "hyprctl -j clients; echo @@; hyprctl -j monitors"]
        stdout: StdioCollector {
            onStreamFinished: shot.parseWindows(text)
        }
    }

    Process {
        id: grabber

        stdout: StdioCollector {
            onStreamFinished: {
                if (text.trim() !== "")
                    win.done(text.trim());
            }
        }
        onExited: (exitCode, exitStatus) => {
            if (exitCode !== 0)
                win.failed();
        }
    }

    // A frame later the panel is off the screen: then grim takes the picture
    Timer {
        id: hideTimer

        interval: 60
        onTriggered: win.finishCapture()
    }

    // The window is not mapped yet when open() runs, so ask for the keyboard again a moment later
    Timer {
        id: focusTimer

        interval: 40
        onTriggered: keys.forceActiveFocus()
    }

    // If the still picture never arrives (no screencopy), carry on without it
    Timer {
        interval: 300
        running: shot.isOpen && !shot.revealed
        onTriggered: shot.beginReveal()
    }

    // Rises smoothly. The discs swing in from the left over a tight dome and unfurl into the dial.
    ParallelAnimation {
        id: openAnim

        NumberAnimation {
            target: shot
            property: "reveal"
            to: 1
            duration: Tokens.sweepMs
            easing.type: Tokens.easeEnter
        }
        NumberAnimation {
            target: shot
            property: "spinIn"
            to: 0
            duration: Tokens.sweepMs + Tokens.moveMs
            easing.type: Tokens.easeEnter
        }
        NumberAnimation {
            target: shot
            property: "fan"
            to: 0
            duration: Tokens.sweepMs + Tokens.ambientMs / 2
            easing.type: Tokens.easeMove
        }
    }

    // Leaving: the dial curls back into the dome and sweeps off right
    ParallelAnimation {
        id: closeAnim

        NumberAnimation {
            target: shot
            property: "reveal"
            to: 0
            duration: Tokens.moveMs + Tokens.fadeMs
            easing.type: Tokens.easeExit
        }
        NumberAnimation {
            target: shot
            property: "spinIn"
            to: -3.2
            duration: Tokens.moveMs + Tokens.fadeMs
            easing.type: Tokens.easeExit
        }
        NumberAnimation {
            target: shot
            property: "fan"
            to: 1
            duration: Tokens.moveMs + Tokens.fadeMs
            easing.type: Tokens.easeExit
        }
    }

    // Slow breath for the ring around the selected disc
    SequentialAnimation {
        running: shot.isOpen && !shot.dragging && !Tokens.reduceMotion
        loops: Animation.Infinite

        NumberAnimation {
            target: shot
            property: "breath"
            from: 0
            to: 1
            duration: Tokens.ambientMs * 2
            easing.type: Tokens.easeAmbient
        }
        NumberAnimation {
            target: shot
            property: "breath"
            from: 1
            to: 0
            duration: Tokens.ambientMs * 2
            easing.type: Tokens.easeAmbient
        }
    }

    // The frame locks on: the brackets start outside and close in, a little past home, and settle
    NumberAnimation {
        id: lockAnim

        target: shot
        property: "lock"
        from: 1
        to: 0
        duration: Tokens.moveMs + Tokens.fadeMs
        easing.type: Tokens.easePop
    }

    // The frame clicks onto a ratio
    NumberAnimation {
        id: snapAnim

        target: shot
        property: "snap"
        from: 1
        to: 0
        duration: Tokens.moveMs + Tokens.fadeMs
        easing.type: Tokens.easeMove
    }

    // The spark: a steady 330px a second round whatever frame it is on; it holds still while you drag
    NumberAnimation {
        target: shot
        property: "orbit"
        from: 0
        to: 100000
        duration: Tokens.ms(300000)
        loops: Animation.Infinite
        running: shot.isOpen && !Tokens.reduceMotion
        paused: running && (!shot.hasTarget || shot.dragging)
    }

    // The scan line crosses the frozen picture once as it arrives
    NumberAnimation {
        id: scanAnim

        target: shot
        property: "scan"
        from: 0
        to: 1
        duration: Tokens.sweepMs
        easing.type: Tokens.easeMove
    }

    // A flash on the guide line when an edge clicks onto it
    NumberAnimation {
        id: guideAnim

        target: shot
        property: "guideFlash"
        from: 1
        to: 0
        duration: Tokens.moveMs
        easing.type: Tokens.easeMove
    }

    // The spectrum runs round the frame, but only while it shows
    NumberAnimation {
        target: shot
        property: "chase"
        from: 0
        to: 1
        duration: Tokens.ms(5000)
        loops: Animation.Infinite
        running: shot.isOpen && shot.heat > 0.01 && !Tokens.reduceMotion
    }

    // A different mode is chosen: the words fade up
    NumberAnimation {
        id: swapAnim

        target: shot
        property: "swap"
        from: 0
        to: 1
        duration: Tokens.baseMs
        easing.type: Tokens.easeMove
    }

    ShotKeys {
        id: keys

        shot: shot
        anchors.fill: parent
    }

    // Everything that is hidden while grim takes the picture
    Item {
        anchors.fill: parent
        visible: !shot.capturing

        ShotBackdrop {
            shot: shot
            anchors.fill: parent
        }
        ShotFrame {
            shot: shot
        }
        ShotLoupe {
            shot: shot
            anchors.fill: parent
        }
        ShotPointer {
            shot: shot
            anchors.fill: parent
        }
        ShotDial {
            shot: shot
        }
    }
}
