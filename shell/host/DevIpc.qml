// Development helper: fake the states the bar shows, and print what the services
// currently report. Lets you check that a colour or animation renders without
// waiting for real data (an update, a download, a notification).
//
// Off unless the shell is started with QS_DEV=1:
//   QS_DEV=1 quickshell -p shell
//
//   qs -p shell ipc call dev unread 3        the bell swings and gets its dot
//   qs -p shell ipc call dev dnd true        the bell shows its slash
//   qs -p shell ipc call dev update available | busy | failed | reboot | none
//   qs -p shell ipc call dev downloads 3 0.4 the network disc counts and fills its ring
//   qs -p shell ipc call dev osd <volume|brightness|mic|caps|num|dnd>   show the on-screen display now
//   qs -p shell ipc call dev status          what every service reports right now
import Quickshell
import Quickshell.Io
import qs.services

IpcHandler {
    target: "dev"
    enabled: Quickshell.env("QS_DEV") === "1"

    function unread(count: int): void {
        NotificationServer.unread = count;
    }

    function dnd(on: bool): void {
        if (NotificationServer.doNotDisturb !== on)
            NotificationServer.toggleDnd();
    }

    function update(mode: string): void {
        UpdaterStatus.busy = mode === "busy";
        UpdaterStatus.available = mode === "available";
        UpdaterStatus.rebootPending = mode === "reboot";
        UpdaterStatus.error = mode === "failed" ? "failed" : "";
        UpdaterStatus.summary = mode === "none" ? "" : mode;
        UpdaterStatus.progress = mode === "busy" ? 0.6 : -1;
    }

    function downloads(count: int, progress: real): void {
        DownloadStatus.active = count;
        DownloadStatus.progress = progress;
    }

    function osd(kind: string): void {
        OsdState.show(kind);
    }

    function status(): string {
        return "notifications: unread=" + NotificationServer.unread + " log=" + NotificationServer.history.length + " dnd=" + NotificationServer.doNotDisturb + "\n" + "network: " + Network.kind + " " + Network.strength + "% " + Network.label + "\n" + "bluetooth: present=" + BluetoothState.present + " powered=" + BluetoothState.powered + " connected=" + BluetoothState.connected + "\n" + "audio: volume=" + Audio.volume.toFixed(2) + " muted=" + Audio.muted + "\n" + "battery: present=" + Power.present + " " + Power.percent + "% charging=" + Power.charging + "\n" + "cpu: " + Sysinfo.cpuPercent + "% ram " + Sysinfo.memUsed.toFixed(1) + "G temp " + Sysinfo.temp;
    }
}
