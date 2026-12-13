pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Small facts about the machine that the bar icon and the panel both show: reboot needed, failed
// units, free disk, uncommitted files, and the system generations. `sysupd/meta.sh` prints them.
// Never put curly braces above "pragma Singleton".

Singleton {
    id: root

    property bool rebootPending: false
    // The next boot would not come up in the system that is running now (after a test, or a
    // boot-only switch)
    property bool bootDiffers: false
    property string kernelRunning: ""
    property int failedUnits: 0
    property var failedNames: []
    property double diskAvail: 0
    property int dirtyFiles: 0
    // [{ id, time, version, kernel, current, running }], newest first
    property var generations: []

    readonly property var currentGen: generations.find(g => g.current) ?? null
    readonly property var runningGen: generations.find(g => g.running) ?? null
    // Everything but the current generation can go
    readonly property int removable: generations.filter(g => !g.current).length

    signal refreshed

    function refresh(): void {
        proc.running = true;
    }

    function parse(text: string): void {
        const gens = [];
        const names = [];
        for (const line of text.split("\n")) {
            if (line.startsWith("reboot="))
                rebootPending = line.endsWith("1");
            else if (line.startsWith("bootdiff="))
                bootDiffers = line.endsWith("1");
            else if (line.startsWith("kernel="))
                kernelRunning = line.slice(7).trim();
            else if (line.startsWith("disk="))
                diskAvail = parseFloat(line.slice(5).split("|")[1]) || 0;
            else if (line.startsWith("U|"))
                names.push(line.slice(2).trim());
            else if (line.startsWith("failed="))
                failedUnits = parseInt(line.slice(7)) || 0;
            else if (line.startsWith("dirty="))
                dirtyFiles = parseInt(line.slice(6)) || 0;
            else if (line.startsWith("G|")) {
                const p = line.split("|");
                gens.push({
                    "id": parseInt(p[1]),
                    "time": parseInt(p[2]) * 1000,
                    "version": p[3],
                    "kernel": p[4],
                    "current": p[5] === "1",
                    "running": p[6] === "1"
                });
            }
        }
        failedNames = names;
        generations = gens.sort((x, y) => y.id - x.id);
        refreshed();
    }

    Process {
        id: proc

        command: ["bash", Quickshell.shellPath("sysupd/meta.sh"), Config.flakeDir]
        stdout: StdioCollector {
            onStreamFinished: root.parse(text)
        }
    }
}
