// The IPC door to the system updater (surfaces/updater), same as the old shell's, and the glue that
// keeps the bar icon (UpdaterStatus) in step with the backend (services/Updater).
//   qs ipc call sysupd toggle | open | close | check | preview | apply | test | boot | cancel
import QtQuick
import Quickshell
import Quickshell.Io
import qs.services

Scope {
    // The schedule has to run with the panel closed
    Component.onCompleted: UpdaterSchedule.start()

    // A scheduled check that failed for want of a network is tried again when it returns
    Connections {
        target: Network

        function onCameOnline(): void {
            Updater.networkBack();
        }
    }

    Binding {
        target: UpdaterStatus
        property: "busy"
        value: Updater.busy
    }
    Binding {
        target: UpdaterStatus
        property: "error"
        value: Updater.error
    }
    Binding {
        target: UpdaterStatus
        property: "available"
        value: Updater.available
    }
    Binding {
        target: UpdaterStatus
        property: "rebootPending"
        value: UpdaterMeta.rebootPending
    }
    Binding {
        target: UpdaterStatus
        property: "summary"
        value: Updater.summary
    }
    Binding {
        target: UpdaterStatus
        property: "progress"
        value: UpdaterProgress.progress
    }

    IpcHandler {
        target: "sysupd"

        function toggle(): void {
            SurfaceState.toggle("updater");
        }

        function open(): void {
            SurfaceState.open("updater");
        }

        function close(): void {
            if (SurfaceState.current === "updater")
                SurfaceState.close();
        }

        function check(): void {
            Updater.check(false);
        }

        function preview(): void {
            Updater.preview();
        }

        // apply and boot ask for a second press (call them twice), like the panel
        function apply(): void {
            Updater.apply();
        }

        function test(): void {
            Updater.tryOut();
        }

        function boot(): void {
            Updater.bootNext();
        }

        function cancel(): void {
            Updater.cancel();
        }
    }
}
