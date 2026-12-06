// Keeps the existing "qs ipc call <target> toggle" binds working. The target is the
// name the bind uses; `surface` is the folder under surfaces/ when the two differ. `seed`
// is text the surface starts with when this bind opens it (the launcher: "pkg ").
//
// The property lives on this Scope, not on the IpcHandler: Qt gives every
// property a changed signal, and IpcHandler warns about signals it finds on itself.
import Quickshell
import Quickshell.Io
import qs.services

Scope {
    id: root

    property string target
    property string surface: target
    property string seed: ""

    // Only a bind that is about to open the launcher leaves text for it: one that closes
    // it (or finds it already open) would leave the text behind for the next open
    function seedOpen(words: string): void {
        if (root.surface === "launcher" && SurfaceState.current !== root.surface)
            Apps.seed = root.seed + words;
    }

    IpcHandler {
        target: root.target

        function toggle(): void {
            root.seedOpen("");
            SurfaceState.toggle(root.surface);
        }

        function open(): void {
            root.seedOpen("");
            SurfaceState.open(root.surface);
        }

        // Open the launcher with this typed in (`qs ipc call pkgsearch search ripgrep`)
        function search(words: string): void {
            root.seedOpen(words);
            SurfaceState.open(root.surface);
        }

        function close(): void {
            if (SurfaceState.current === root.surface)
                SurfaceState.close();
        }
    }
}
