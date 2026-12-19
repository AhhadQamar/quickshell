// The IPC door for the volume and brightness keys, so that a key press is always answered by
// the on-screen display, even when the value cannot move (volume up at 100%, brightness
// down at its lowest): the OSD itself only notices values that change.
//   qs ipc call osd volume up | down | mute
//   qs ipc call osd brightness up | down
//   qs ipc call osd mic mute
// A step is 5%. Volume stops at 100%, and goes up from muted. Brightness steps like
// `brightnessctl -e4 -n2 set 5%+`.
import QtQuick
import Quickshell
import Quickshell.Io
import qs.services

Scope {
    IpcHandler {
        target: "osd"

        function volume(action: string): void {
            if (action === "mute") {
                Audio.toggleMute();
            } else if (action === "up" || action === "down") {
                if (action === "up" && Audio.muted)
                    Audio.toggleMute();
                Audio.nudge(action === "up" ? 1 : -1);
            }
            OsdState.show("volume");
        }

        function brightness(action: string): void {
            // The same curve and floor as the key binds always used: -e4 (exponential, so the
            // low end moves in finer steps) and -n2 (never fully dark)
            if (action === "up" || action === "down")
                Quickshell.execDetached(["brightnessctl", "-q", "-e4", "-n2", "set", action === "up" ? "5%+" : "5%-"]);
            OsdState.show("brightness");
        }

        function mic(action: string): void {
            if (action === "mute")
                Audio.toggleMic();
            OsdState.show("mic");
        }
    }
}
