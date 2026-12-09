// `qs ipc call downloads ...`. toggle, open and close work like every surface's; the rest talk to the
// downloads services directly, whether or not the panel is open. See docs/IPC.md.
import Quickshell
import Quickshell.Io
import qs.services

Scope {
    IpcHandler {
        target: "downloads"

        function toggle(): void {
            SurfaceState.toggle("downloads");
        }

        function open(): void {
            SurfaceState.open("downloads");
        }

        function close(): void {
            if (SurfaceState.current === "downloads")
                SurfaceState.close();
        }

        // Links, magnets, .torrent paths and curl commands, by the same rules as the panel's pill
        // (a video page goes to yt-dlp, a file to aria2); only the panel shows a preview first
        function add(link: string): string {
            if (link.trim() === "")
                return "error: nothing to add";
            const n = DownloadAdd.addText(link, "", false, null);
            return n > 0 ? "ok: " + n : "error: " + (Downloads.note || "nothing added");
        }

        // One download with its own headers: {"url", "referer", "cookie", "headers": [], "out", "dir"}
        function addx(spec: string): string {
            return DownloadAdd.addSpec(spec);
        }

        // Always yt-dlp
        function grab(link: string): string {
            return DownloadGrabs.grabLink(link) > 0 ? "queued" : "skipped";
        }

        function schedule(state: string): string {
            if (state === "on" || state === "off" || state === "toggle")
                DownloadSchedule.setSchedule(state === "toggle" ? !DownloadSchedule.schedOn : state === "on");
            return DownloadSchedule.schedOn ? "on" : "off";
        }

        function whendone(mode: string): string {
            if (mode === "cancel") {
                DownloadSchedule.cancelAction();
                return "ok";
            }
            return DownloadSchedule.setWhenDone(mode);
        }

        function cancelaction(): void {
            DownloadSchedule.cancelAction();
        }

        function usage(): string {
            return DownloadUsage.summary();
        }

        function pause(): void {
            DownloadSchedule.pauseEverything();
        }

        function resume(): void {
            DownloadSchedule.resumeAll();
        }
    }
}
