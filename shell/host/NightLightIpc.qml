// The IPC door to the night light (surfaces/nightlight), same as the old shell's.
//   qs ipc call nightlight toggle | open | close | power | reapply
//   power     switch the filter on or off without opening the panel
//   reapply   send the filter again (hypridle calls this after waking the screen)
import QtQuick
import Quickshell
import Quickshell.Io
import qs.services

Scope {
    // The filter has to keep working with the panel closed: start the daemon now
    Component.onCompleted: NightLight.start()

    IpcHandler {
        target: "nightlight"

        function toggle(): void {
            SurfaceState.toggle("nightlight");
        }

        function open(): void {
            SurfaceState.open("nightlight");
        }

        function close(): void {
            if (SurfaceState.current === "nightlight")
                SurfaceState.close();
        }

        function power(): void {
            NightLight.togglePower();
        }

        function reapply(): void {
            NightLight.reapply();
        }
    }
}
