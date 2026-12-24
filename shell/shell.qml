//@ pragma UseQApplication
// ^ Tray apps' own menus (Quit, Settings) are platform menus and need it.
// Entry point of the shell:  qs -p /path/to/shell
// Everything else lives in the folders next to this file; see docs/ARCHITECTURE.md.
import QtQuick
import Quickshell
import Quickshell.Io
import qs.host
import qs.standalone
import qs.services

ShellRoot {
    Host {}
    // Keeps watching aria2 (and the bar's network disc up to date) while the panel is closed
    Component.onCompleted: {
        Downloads.start();
        PolkitState.start();
    }
    Toasts {}
    Lock {}
    Screenshot {}

    // Fake states and a status dump for development: see host/DevIpc.qml
    DevIpc {}

    // One IPC door per surface: the Hyprland binds call these (see docs/IPC.md).
    DownloadsIpc {}
    SurfaceIpc {
        target: "launcher"
    }
    // The package search bind: the launcher, started on "pkg "
    SurfaceIpc {
        target: "pkgsearch"
        surface: "launcher"
        seed: "pkg "
    }
    SurfaceIpc {
        target: "quick"
    }
    NotificationsIpc {}
    WallpaperIpc {}
    InboxIpc {}
    ClockIpc {}
    MusicIpc {}
    ClipboardIpc {}
    ScreenTimeIpc {}
    NightLightIpc {}
    OsdIpc {}
    UpdaterIpc {}
    SurfaceIpc {
        target: "powermenu"
        surface: "power"
    }

    // Generic control, handy for testing:  qs ipc call shell open downloads
    IpcHandler {
        target: "shell"

        function open(name: string): void {
            SurfaceState.open(name);
        }

        function close(): void {
            SurfaceState.close();
        }

        function status(): string {
            return SurfaceState.current === "" ? "closed" : SurfaceState.current;
        }
    }
}
