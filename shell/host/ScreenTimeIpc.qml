// The IPC door to the screen time panel (surfaces/screentime), same as the old shell's.
//   qs ipc call screentime toggle | open | close
//   qs ipc call screentime show day | week | month
import Quickshell
import Quickshell.Io
import qs.services

Scope {
    IpcHandler {
        target: "screentime"

        function toggle(): void {
            SurfaceState.toggle("screentime");
        }

        function open(): void {
            SurfaceState.open("screentime");
        }

        function close(): void {
            if (SurfaceState.current === "screentime")
                SurfaceState.close();
        }

        function show(r: string): void {
            if (ScreenTime.ranges.indexOf(r) < 0)
                return;
            // Set the range first, then open: opening starts from today in that range
            ScreenTime.range = r;
            SurfaceState.open("screentime");
        }
    }
}
