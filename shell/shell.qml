// Entry point of the new shell. Run it beside the old one:  qs -p /path/to/shell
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

    // Same targets as the old shell, so the Hyprland binds keep working.
    // Add one line here per surface as it is migrated.
    DownloadsIpc {}
    SurfaceIpc {
        target: "launcher"
    }
    // The old package search bind: the launcher, started on "pkg "
    SurfaceIpc {
        target: "pkgsearch"
        surface: "launcher"
        seed: "pkg "
    }
    NotificationsIpc {}
    WallpaperIpc {}
    InboxIpc {}
    ClockIpc {}
    MusicIpc {}
    ClipboardIpc {}
    ScreenTimeIpc {}
    NightLightIpc {}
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
