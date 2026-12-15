// The IPC door to the Inbox (surfaces/inbox), same as the old shell's.
//   qs ipc call capture toggle | open | close
//   qs ipc call capture show daily          open straight into a mode (note | daily | task)
//   qs ipc call capture add "<text>"        save a note without opening the panel
//   qs ipc call capture daily "<text>"      append to today's daily note
//   qs ipc call capture task "<text>"       append a - [ ] task
import Quickshell.Io
import qs.services

IpcHandler {
    target: "capture"

    function toggle(): void {
        SurfaceState.toggle("inbox");
    }

    function open(): void {
        SurfaceState.open("inbox");
    }

    function show(which: string): void {
        Inbox.mode = Math.max(0, Inbox.modes.findIndex(m => m.id === which));
        SurfaceState.open("inbox");
    }

    function close(): void {
        if (SurfaceState.current === "inbox")
            SurfaceState.close();
    }

    function add(text: string): void {
        Inbox.save(0, text, false);
    }

    function daily(text: string): void {
        Inbox.save(1, text, false);
    }

    function task(text: string): void {
        Inbox.save(2, text, false);
    }
}
