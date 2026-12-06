// The "clipboard" target: toggle, open, close, clear the history (pins stay), pin the
// newest entry, and private mode. The clipboard service starts with the shell.
import Quickshell.Io
import qs.services

IpcHandler {
    target: "clipboard"

    function toggle(): void {
        SurfaceState.toggle("clipboard");
    }

    function open(): void {
        SurfaceState.open("clipboard");
    }

    function close(): void {
        if (SurfaceState.current === "clipboard")
            SurfaceState.close();
    }

    function clear(): void {
        ClipboardState.wipe();
    }

    function pin(): string {
        return ClipboardActions.pinNewest();
    }

    function incognito(mode: string): string {
        if (mode === "on" || mode === "off" || mode === "toggle")
            ClipboardState.setPaused(mode === "toggle" ? !ClipboardState.paused : mode === "on");
        return ClipboardState.paused ? "on" : "off";
    }

}
