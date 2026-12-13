pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// How far a build is, for the bar chip's ring. nix prints no percentage, so this is an estimate:
// the plan nix announces once it has evaluated ("these 12 derivations will be built", "these 40
// paths will be fetched") counted against the "building" and "copying path" lines that follow, or,
// before that, how long your last real build took. services/Updater starts it, feeds it the
// output lines, and stops it when the build is over. Never put curly braces above "pragma Singleton".

Singleton {
    id: root

    readonly property string historyPath: Config.stateDir + "/sysupd.json"
    property var history: ({})
    // Counting and timing only while a build runs, not during the switch
    property bool timing: false
    property double startMs: 0
    property real elapsedSec: 0
    property bool planSeen: false
    property int toBuild: 0
    property int toFetch: 0
    property int buildsStarted: 0
    property int fetchesStarted: 0

    readonly property int planTotal: toBuild + toFetch
    // Builds that have finished are the ones before the newest started
    readonly property real stepsDone: Math.min(planTotal, Math.max(0, buildsStarted - 1) + fetchesStarted)
    readonly property real lastBuildSec: history.build > 0 ? history.build : 0
    // 0..1, or -1 when there is nothing to go by yet (the very first build)
    readonly property real progress: {
        if (!timing)
            return -1;
        if (planSeen && planTotal > 0)
            return Math.min(0.97, stepsDone / planTotal);
        if (lastBuildSec > 0)
            return Math.min(0.95, elapsedSec / lastBuildSec);
        return -1;
    }

    function begin(): void {
        startMs = Date.now();
        elapsedSec = 0;
        planSeen = false;
        toBuild = 0;
        toFetch = 0;
        buildsStarted = 0;
        fetchesStarted = 0;
        timing = true;
    }

    function stop(): void {
        timing = false;
    }

    // Read one line of nix output for the plan and the steps
    function feed(line: string): void {
        if (!timing)
            return;
        let m = line.match(/^(?:these (\d+) derivations|this derivation) will be built/);
        if (m) {
            toBuild = m[1] ? parseInt(m[1]) : 1;
            planSeen = true;
            return;
        }
        m = line.match(/^(?:these (\d+) paths|this path) will be fetched/);
        if (m) {
            toFetch = m[1] ? parseInt(m[1]) : 1;
            planSeen = true;
            return;
        }
        if (line.startsWith("building '/nix/store/"))
            buildsStarted++;
        else if (line.startsWith("copying path '"))
            fetchesStarted++;
    }

    // Remember how long a real build took, for the next estimate. A rebuild of something already
    // built (an apply right after a preview) takes seconds and says nothing about the next one.
    function record(): void {
        const sec = (Date.now() - startMs) / 1000;
        if (sec < 30)
            return;
        history = {
            "build": Math.round(sec)
        };
        writer.command = ["sh", "-c", 'mkdir -p "$(dirname "$2")" && printf "%s" "$1" > "$2.tmp" && mv -f "$2.tmp" "$2"', "sh", JSON.stringify(history), historyPath];
        writer.running = true;
    }

    Timer {
        interval: 1000
        repeat: true
        running: root.timing
        onTriggered: root.elapsedSec = (Date.now() - root.startMs) / 1000
    }

    FileView {
        path: root.historyPath
        onLoaded: {
            try {
                root.history = JSON.parse(text());
            } catch (e) {
                root.history = {};
            }
        }
    }

    Process {
        id: writer
    }
}
