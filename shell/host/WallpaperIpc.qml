// The "wallpaper" target: toggle, open, close, and rescan the folder.
import Quickshell.Io
import qs.services

IpcHandler {
    target: "wallpaper"

    function toggle(): void {
        SurfaceState.toggle("wallpaper");
    }

    function open(): void {
        SurfaceState.open("wallpaper");
    }

    function close(): void {
        if (SurfaceState.current === "wallpaper")
            SurfaceState.close();
    }

    function rescan(): void {
        Wallpapers.rescan();
    }
}
