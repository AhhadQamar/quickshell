// Keeps the existing "qs ipc call <target> toggle" binds working. The target is the
// name the bind uses; `surface` is the folder under surfaces/ when the two differ.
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

    IpcHandler {
        target: root.target

        function toggle(): void {
            SurfaceState.toggle(root.surface);
        }

        function open(): void {
            SurfaceState.open(root.surface);
        }

        function close(): void {
            if (SurfaceState.current === root.surface)
                SurfaceState.close();
        }
    }
}
