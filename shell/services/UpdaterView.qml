// What the updater panel says: the state for its status card and the notices under it.
// Derived from services/Updater and UpdaterMeta; nothing here acts.
pragma Singleton
import QtQuick
import Quickshell
import qs.core

Singleton {
    id: root

    readonly property var up: Updater
    readonly property var meta: UpdaterMeta

    // What the status card says
    readonly property string mode: up.error !== "" ? "failed" : (up.busy ? "busy" : (up.available ? "available" : (meta.rebootPending ? "reboot" : "ok")))
    readonly property string headline: up.error !== "" ? "Something went wrong" : (up.busy ? up.summary : (up.available ? up.count + (up.count === 1 ? " input behind" : " inputs behind") : (meta.rebootPending ? "Restart to finish" : (up.lastChecked !== "" ? "Up to date" : "Not checked yet"))))
    readonly property string subline: up.error !== "" ? up.error : up.busy ? running : (up.previewed ? up.upgraded + " upgraded  ·  " + up.added + " new  ·  " + up.removed + " removed" : (up.available ? "Preview to see which packages change" : (up.lastChecked !== "" ? "" : "Press R to check for updates")))
    // While something runs: how many steps, how long so far, how long it took last time
    readonly property string running: {
        const p = UpdaterProgress;
        const parts = [];
        if (p.planTotal > 0)
            parts.push(p.stepsDone + " of " + p.planTotal + " steps");
        if (p.elapsedSec >= 1)
            parts.push(span(p.elapsedSec));
        if (p.lastBuildSec > 0)
            parts.push("last build took " + span(p.lastBuildSec));
        return parts.length > 0 ? parts.join("  ·  ") : "The Log tab shows the output";
    }
    // The system running now, as facts for the tiles
    readonly property var facts: {
        const g = meta.generations.find(x => x.current);
        const out = [];
        if (g) {
            out.push({
                "name": "Generation",
                "value": "#" + g.id
            });
            if (g.kernel !== "")
                out.push({
                    "name": "Kernel",
                    "value": g.kernel
                });
        }
        if (UpdaterProgress.lastBuildSec > 0)
            out.push({
                "name": "Last build",
                "value": span(UpdaterProgress.lastBuildSec)
            });
        return out;
    }

    function span(seconds: real): string {
        const s = Math.round(seconds);
        return (s >= 60 ? Math.floor(s / 60) + " min " : "") + s % 60 + " s";
    }

    // Things to know, under the status card
    readonly property var notices: {
        const h = [];
        if (meta.rebootPending)
            h.push({
                "text": "The running kernel is not the installed one.",
                "action": "Reboot"
            });
        else if (meta.bootDiffers)
            h.push({
                "text": "The next boot differs from the system running now."
            });
        if (up.kernelChange)
            h.push({
                "text": "The preview has a new kernel."
            });
        if (meta.failedUnits > 0)
            h.push({
                "text": meta.failedUnits + " failed " + (meta.failedUnits === 1 ? "unit" : "units") + ": " + meta.failedNames.slice(0, 3).join(", "),
                "bad": true
            });
        if (meta.dirtyFiles > 0)
            h.push({
                "text": meta.dirtyFiles + " uncommitted " + (meta.dirtyFiles === 1 ? "file" : "files") + " in the flake."
            });
        if (up.skipped !== "")
            h.push({
                "text": "Last scheduled check skipped: " + up.skipped + "."
            });
        return h;
    }

    // ---- The build view ----
    // A preview or a run; a rollback only switches, so it has no stages to show
    readonly property bool staged: up.phase === "building" || (up.phase === "applying" && up.runMode !== "rollback")
    // Nix prints its plan once it has evaluated; activation is announced by the script
    readonly property int stage: up.phase === "applying" && up.applyStage === "switch" ? 2 : (UpdaterProgress.planSeen || UpdaterProgress.buildsStarted + UpdaterProgress.fetchesStarted > 0 ? 1 : 0)
    readonly property var steps: {
        const p = UpdaterProgress;
        const out = [
            {
                "name": "Evaluate",
                "detail": ""
            },
            {
                "name": "Build",
                "detail": p.planTotal > 0 ? p.stepsDone + " of " + p.planTotal : ""
            }
        ];
        if (up.phase === "applying")
            out.push({
                "name": up.runMode === "boot" ? "Boot entry" : "Activate",
                "detail": ""
            });
        return out;
    }
    // The newest line of output, without the store paths' hashes
    readonly property string nowLine: up.logLines.length > 0 ? up.logLines[up.logLines.length - 1].replace(/\/nix\/store\/[a-z0-9]{32}-/g, "") : ""

    // The updates panel's keys, for its "?" sheet
    readonly property var shortcuts: [
        {
            "k": ["R"],
            "d": "Check for updates"
        },
        {
            "k": ["P"],
            "d": "Preview the packages that change"
        },
        {
            "k": ["A", "B"],
            "d": "Apply, or make it the next boot (twice)"
        },
        {
            "k": ["T"],
            "d": "Try it without making it the boot default"
        },
        {
            "k": ["C"],
            "d": "Cancel a check or a build"
        },
        {
            "k": ["1", "–", "3"],
            "d": "Updates, Generations, Log"
        },
        Nav.rowUpDown("Pick a row"),
        {
            "k": ["Enter"],
            "d": "Switch to the generation (twice)"
        },
        {
            "k": ["Del"],
            "d": "Delete the generation (twice)"
        },
        {
            "k": ["Esc"],
            "d": "Close"
        }
    ]
}
