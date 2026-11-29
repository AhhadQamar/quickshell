// Keeps the existing "qs ipc call <target> toggle" binds working.
import Quickshell.Io
import qs.services

IpcHandler {
    function toggle(): void {
        SurfaceState.toggle(target);
    }

    function open(): void {
        SurfaceState.open(target);
    }

    function close(): void {
        if (SurfaceState.current === target)
            SurfaceState.close();
    }
}
