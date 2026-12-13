pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import qs.core

// The system updater's backend: checks whether the flake inputs have moved, previews what an update
// would change, applies it, and keeps the state the bar icon (UpdaterStatus) and the panel
// (surfaces/updater) both show. Nothing touches the repo until you apply, and the periodic check
// never builds anything. The scripts are in sysupd/; machine facts are UpdaterMeta, the build
// estimate is UpdaterProgress. Never put curly braces above "pragma Singleton".

Singleton {
    id: root

    // The nixosConfigurations entry to build: a fallback until `hostname` answers
    property string host: Config.flakeHost
    readonly property string work: (Quickshell.env("XDG_RUNTIME_DIR") || "/tmp") + "/sysupd"
    readonly property string newLock: work + "/flake.lock"

    // idle | checking | building | applying | cleaning
    property string phase: "idle"
    property string error: ""
    property string lastChecked: ""
    // Why the last scheduled check did not run, or ""
    property string skipped: ""
    // The running check came from the schedule, and a failed one is waiting to be retried
    property bool quietCheck: false
    property bool retryPending: false
    // [{ name, from, to, days }] flake inputs that would move
    property var changes: []
    // After preview(): [{ name, change, size, kind: up|add|rem }]
    property var diff: []
    property bool previewed: false
    property int upgraded: 0
    property int added: 0
    property int removed: 0
    property var logLines: []
    // The one action waiting for its second press, or "": apply, boot, reboot, clean, all, del:N, roll:N
    property string armed: ""
    // What the running apply does: switch | test | boot | rollback
    property string runMode: "switch"
    // While applying: "build" (can be cancelled) then "switch" (cannot)
    property string applyStage: "build"
    property string cleanKind: "all"
    property int rollbackTarget: 0
    // Free disk before a cleanup, to report how much it freed; -1 when idle
    property double freedFrom: -1
    property bool cancelled: false
    // sha256 of the candidate lock the panel is showing, and what the preview was built from
    // (that hash, or "local" for the repo as it is)
    property string candidateHash: ""
    property string previewTag: ""
    property string notifiedSig: ""

    readonly property bool busy: phase !== "idle"
    // Checking and building only read; stopping them is safe. Once the root step starts, it is not.
    readonly property bool cancellable: phase === "checking" || phase === "building" || (phase === "applying" && applyStage === "build")
    readonly property int count: changes.length
    readonly property bool available: count > 0
    readonly property string currentTag: available ? candidateHash : "local"
    // A new kernel in the preview means the next boot differs from this one
    readonly property bool kernelChange: previewed && diff.some(r => /^linux(-\d|$)/.test(r.name))
    readonly property string summary: {
        if (phase === "checking")
            return "Checking for updates…";
        if (phase === "building")
            return "Building…";
        if (phase === "applying") {
            if (runMode === "rollback")
                return "Switching to #" + rollbackTarget + "…";
            if (applyStage === "build")
                return "Building…";
            return runMode === "test" ? "Activating test build…" : (runMode === "boot" ? "Writing boot entry…" : "Switching…");
        }
        if (phase === "cleaning")
            return "Cleaning up…";
        if (error !== "")
            return error;
        const parts = [];
        if (available)
            parts.push(count + (count === 1 ? " input" : " inputs") + " behind");
        if (UpdaterMeta.rebootPending)
            parts.push("reboot needed");
        else if (UpdaterMeta.bootDiffers)
            parts.push("next boot differs");
        return parts.length > 0 ? parts.join(" · ") : "Up to date";
    }

    // ---- Actions ------------------------------------------------------------
    // The first press arms an action and the second does it; the arm lapses after a few seconds.
    // True when this press was the second one.
    function confirm(key: string): bool {
        if (armed === key) {
            armed = "";
            return true;
        }
        armed = key;
        armTimer.restart();
        return false;
    }

    // quiet = a check nobody asked for (the schedule): if it fails the bar is left alone and it is
    // tried again later, instead of showing an error
    function check(quiet: bool): void {
        if (busy)
            return;
        quietCheck = quiet === true;
        phase = "checking";
        error = "";
        skipped = "";
        cancelled = false;
        checkProc.running = true;
    }

    // Stop a check or a build. Never applies to the switch itself.
    function cancel(): void {
        if (!cancellable)
            return;
        cancelled = true;
        if (phase === "checking")
            checkProc.running = false;
        else if (phase === "building")
            buildProc.running = false;
        else
            applyProc.running = false;
    }

    // Build the system and list what would change against the running one: with the pending
    // updates if there are any, otherwise with just your local edits. Heavy, so manual.
    function preview(): void {
        if (busy)
            return;
        phase = "building";
        error = "";
        cancelled = false;
        logLines = [];
        diff = [];
        previewed = false;
        previewTag = currentTag;
        UpdaterProgress.begin();
        buildProc.running = true;
    }

    function startRun(mode: string): void {
        runMode = mode;
        applyStage = "build";
        armed = "";
        phase = "applying";
        error = "";
        cancelled = false;
        logLines = [];
        UpdaterProgress.begin();
        applyProc.running = true;
    }

    // Build and activate, and make it the boot default (like `nh os switch`): two presses
    function apply(): void {
        if (!busy && confirm("apply"))
            startRun("switch");
    }

    // Activate without making it the boot default (`nh os test`); a reboot undoes it
    function tryOut(): void {
        if (!busy)
            startRun("test");
    }

    // Make it the boot default without activating (`nh os boot`): two presses
    function bootNext(): void {
        if (!busy && confirm("boot"))
            startRun("boot");
    }

    function reboot(): void {
        if (!busy && confirm("reboot"))
            Quickshell.execDetached(["systemctl", "reboot"]);
    }

    function startClean(kind: string): void {
        cleanKind = kind;
        freedFrom = UpdaterMeta.diskAvail;
        phase = "cleaning";
        error = "";
        logLines = [];
        cleanProc.running = true;
    }

    function deleteGen(id: int): void {
        if (!busy && confirm("del:" + id))
            startClean(String(id));
    }

    // Every generation except the current one
    function deleteAll(): void {
        if (!busy && confirm("all"))
            startClean("all");
    }

    // Generations older than the configured number of days
    function collect(): void {
        if (!busy && confirm("clean"))
            startClean("old");
    }

    function rollback(id: int): void {
        if (busy || !confirm("roll:" + id))
            return;
        rollbackTarget = id;
        runMode = "rollback";
        applyStage = "switch";
        phase = "applying";
        error = "";
        logLines = [];
        rollbackProc.running = true;
    }

    function copyLog(): void {
        Quickshell.execDetached(["sh", "-c", 'printf "%s" "$1" | wl-copy', "sh", logLines.join("\n")]);
    }

    // ---- Results ------------------------------------------------------------
    function pushLog(line: string): void {
        UpdaterProgress.feed(line);
        if (phase === "applying" && line.startsWith("==> activating")) {
            UpdaterProgress.record();
            UpdaterProgress.stop();
            applyStage = "switch";
        }
        logLines = logLines.concat([line]).slice(-300);
    }

    function notify(title: string, body: string): void {
        Quickshell.execDetached(["notify-send", "-a", "System", "-i", "system-software-update", title, body]);
    }

    // A failed check: only one you started yourself reports it, the schedule tries again later
    function checkFailed(message: string): void {
        if (quietCheck) {
            console.warn("sysupd: scheduled check failed: " + message);
            retryPending = true;
            retryTimer.restart();
        } else {
            error = message;
        }
    }

    // host/UpdaterIpc calls this when the network comes back
    function networkBack(): void {
        if (retryPending && !busy) {
            retryPending = false;
            check(true);
        }
    }

    function onCheck(text: string): void {
        phase = "idle";
        if (cancelled) {
            cancelled = false;
            return;
        }
        const e = text.indexOf("###ERR");
        if (e >= 0) {
            checkFailed("Check failed: " + text.slice(e + 6).trim().slice(0, 140));
            return;
        }
        const o = text.indexOf("###OLD");
        const n = text.indexOf("###NEW");
        if (o < 0 || n < 0) {
            checkFailed("Check failed: nothing came back");
            return;
        }
        try {
            changes = NixParse.lockChanges(JSON.parse(text.slice(o + 6, n)), JSON.parse(text.slice(n + 6)));
        } catch (err) {
            checkFailed("Check failed: could not read flake.lock");
            return;
        }
        lastChecked = Qt.formatDateTime(new Date(), "h:mm AP");
        retryPending = false;
        retryTimer.stop();
        const h = text.match(/###HASH ([0-9a-f]{64})/);
        candidateHash = h ? h[1] : "";
        // A preview stays while it is still of what would be built now
        if (previewTag !== currentTag) {
            previewed = false;
            diff = [];
        }
        // One toast per distinct set of updates, not one per check
        const sig = changes.map(c => c.name + c.to).join(",");
        if (available && sig !== notifiedSig) {
            notifiedSig = sig;
            notify("Updates available", count + (count === 1 ? " flake input has" : " flake inputs have") + " newer versions");
        }
        UpdaterMeta.refresh();
    }

    function finish(ok: bool, doneTitle: string, failMessage: string, code: int): void {
        const cleaning = phase === "cleaning";
        phase = "idle";
        UpdaterProgress.stop();
        if (ok) {
            // A finished cleanup reports once the meta knows how much it freed
            if (!cleaning)
                notify(doneTitle, "");
        } else {
            freedFrom = -1;
            // pkexec: 126 = dialog dismissed, 127 = not authorised
            if (code === 126 || code === 127) {
                error = "Authentication cancelled";
            } else {
                error = code === 3 ? "The update changed since the check; check again" : (code === 4 ? "Root helper not installed; see the Log tab" : failMessage);
                notify(failMessage, "Open the updater and check the Log tab.");
            }
        }
        UpdaterMeta.refresh();
    }

    Connections {
        target: UpdaterMeta

        // A cleanup just finished: say how much room it made
        function onRefreshed(): void {
            if (root.freedFrom < 0)
                return;
            const d = UpdaterMeta.diskAvail - root.freedFrom;
            root.freedFrom = -1;
            const msg = d > 0 ? "Freed " + NixParse.fmtBytes(d) : "Nothing to free";
            root.pushLog("==> " + msg);
            root.notify("Cleanup finished", msg);
        }
    }

    Component.onCompleted: {
        hostProc.running = true;
        UpdaterMeta.refresh();
    }

    // A pending "press again" lapses after a few seconds
    Timer {
        id: armTimer

        interval: 4000
        onTriggered: root.armed = ""
    }

    // After a failed scheduled check (usually no network), once more in a while
    Timer {
        id: retryTimer

        interval: 300000
        onTriggered: root.networkBack()
    }

    // ---- Processes ----------------------------------------------------------
    Process {
        id: checkProc

        command: ["bash", Quickshell.shellPath("sysupd/check.sh"), Config.flakeDir, root.newLock]
        stdout: StdioCollector {
            onStreamFinished: root.onCheck(text)
        }
    }

    Process {
        id: hostProc

        command: ["hostname"]
        stdout: StdioCollector {
            onStreamFinished: {
                const h = text.trim();
                if (h !== "")
                    root.host = h;
            }
        }
    }

    Process {
        id: buildProc

        command: ["bash", Quickshell.shellPath("sysupd/build.sh"), Config.flakeDir, root.available ? root.newLock : "", root.work + "/preview", root.host]
        stdout: SplitParser {
            onRead: data => root.pushLog(data)
        }
        onExited: (exitCode, exitStatus) => {
            if (root.cancelled) {
                root.cancelled = false;
                root.phase = "idle";
                UpdaterProgress.stop();
                root.pushLog("Cancelled.");
            } else if (exitCode === 0) {
                UpdaterProgress.record();
                UpdaterProgress.stop();
                diffProc.running = true;
            } else {
                root.finish(false, "", "Build failed", exitCode);
            }
        }
    }

    Process {
        id: diffProc

        command: ["nix", "store", "diff-closures", "/run/current-system", root.work + "/preview"]
        stdout: StdioCollector {
            onStreamFinished: {
                const d = NixParse.parseDiff(text);
                root.diff = d.rows;
                root.upgraded = d.up;
                root.added = d.add;
                root.removed = d.rem;
                root.previewed = true;
                root.phase = "idle";
            }
        }
    }

    Process {
        id: applyProc

        command: ["bash", Quickshell.shellPath("sysupd/apply.sh"), Config.flakeDir, root.available ? root.newLock : "", root.work, root.host, Config.commitLock ? "1" : "0", root.changes.map(c => c.name + " " + c.from + " -> " + c.to).join("\n"), root.available ? root.candidateHash : "", root.runMode]
        stdout: SplitParser {
            onRead: data => root.pushLog(data)
        }
        onExited: (exitCode, exitStatus) => {
            if (root.cancelled) {
                root.cancelled = false;
                // A Cancel that arrived after the build is ignored by the script, which then
                // finishes the switch: that is reported normally
                if (root.applyStage === "build") {
                    root.phase = "idle";
                    UpdaterProgress.stop();
                    root.pushLog("Cancelled.");
                    return;
                }
            }
            // A test leaves flake.lock alone, so the update is still pending
            if (exitCode === 0 && root.runMode !== "test") {
                root.changes = [];
                root.previewed = false;
                root.diff = [];
            }
            const m = root.runMode;
            root.finish(exitCode === 0, m === "test" ? "System activated for testing" : (m === "boot" ? "Boot entry updated, reboot to use it" : "System updated"), m === "test" ? "Test failed" : (m === "boot" ? "Boot setup failed" : "Switch failed"), exitCode);
        }
    }

    Process {
        id: rollbackProc

        command: ["bash", Quickshell.shellPath("sysupd/rollback.sh"), String(root.rollbackTarget)]
        stdout: SplitParser {
            onRead: data => root.pushLog(data)
        }
        onExited: (exitCode, exitStatus) => root.finish(exitCode === 0, "Switched to generation " + root.rollbackTarget, "Rollback failed", exitCode)
    }

    Process {
        id: cleanProc

        command: ["bash", Quickshell.shellPath("sysupd/clean.sh"), root.cleanKind, String(Config.generationKeepDays)]
        stdout: SplitParser {
            onRead: data => root.pushLog(data)
        }
        onExited: (exitCode, exitStatus) => root.finish(exitCode === 0, "", "Delete failed", exitCode)
    }
}
