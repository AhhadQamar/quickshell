// The "notifications" target: the usual toggle, open, close, plus the ones the binds
// and scripts use (clear, dnd, dndfor, unread). Replaces the plain SurfaceIpc for it.
import Quickshell.Io
import qs.services

IpcHandler {
    target: "notifications"

    function toggle(): void {
        SurfaceState.toggle("notifications");
    }

    function open(): void {
        SurfaceState.open("notifications");
    }

    function close(): void {
        if (SurfaceState.current === "notifications")
            SurfaceState.close();
    }

    function clear(): void {
        NotificationServer.clearHistory();
    }

    function dnd(): void {
        NotificationServer.toggleDnd();
    }

    function dndfor(minutes: int): void {
        NotificationServer.dndFor(minutes);
    }

    function unread(): string {
        return String(NotificationServer.unread);
    }
}
