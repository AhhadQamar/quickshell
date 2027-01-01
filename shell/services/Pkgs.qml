pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Package search for the launcher: a local index of the nixpkgs your flake is pinned to
// (so what you find is what you can install), instant search over it, details for the
// package the launcher is on, and what can be done with it. The scripts are in
// nixsearch/; they need `nix` and `jq`. No visuals: the launcher draws `card`.

Singleton {
    id: root

    // Where the index is kept (a shared cache, so a rebuild is only needed when it is missing)
    readonly property string dir: (Quickshell.env("XDG_CACHE_HOME") || Config.home + "/.cache") + "/qs-nixsearch"

    // ---- Search ---------------------------------------------------------
    property string query: ""
    // [{ attr, version, desc }], best first, and the query they answer
    property var results: []
    property string resultsFor: ""
    property bool searching: false

    // ---- The index ------------------------------------------------------
    property int indexCount: 0
    property real indexTime: 0
    property string ref: ""
    property bool building: false
    property string buildNote: ""
    readonly property bool ready: indexCount > 0
    // The nixpkgs revision it was built from, short; and the reference commands use
    readonly property string refShort: {
        const rev = ref.match(/[0-9a-f]{40}/);
        return rev ? rev[0].slice(0, 7) : (ref.indexOf(":") >= 0 ? "pinned" : ref);
    }
    readonly property string flakeRef: ref !== "" ? ref : "nixpkgs"

    // ---- The package the launcher is on ---------------------------------
    property string selected: ""
    // { homepage, license, mainProgram, unfree, broken, longDescription }
    property var info: ({})
    // What was found out about each package ({ info, listed } by attribute): looking at one
    // again is then instant, and nix does not evaluate it twice
    property var cache: ({})
    property bool infoLoaded: false
    property bool listed: false
    property bool addArmed: false
    property string message: ""

    readonly property var current: results.find(r => r.attr === selected) ?? null

    // What the launcher's card says about the chosen row: the package, or (no package
    // chosen: the index row) the index. `actions` are lines for ActionList; `id` says
    // what `act` does.
    readonly property var card: {
        if (current === null) {
            return {
                "kicker": "Package search",
                "name": ready ? "nixpkgs " + refShort : "No package index yet",
                "meta": message !== "" ? message : (building ? (buildNote || "Starting…") : (ready ? grouped(indexCount) + " packages  ·  built " + age(indexTime) : "")),
                "body": ready ? "Type after pkg to search them. The index is built by hand and takes a minute or two (it needs nix and jq)." : "Build it once, which takes a minute or two and needs nix and jq, and searching is instant after that.",
                "actions": building ? [] : [
                    {
                        "name": (ready ? "Rebuild the index" : "Build the index") + "  ↵",
                        "id": "build"
                    }
                ]
            };
        }
        const facts = [];
        if (infoLoaded) {
            if (info.license)
                facts.push(info.license);
            if (info.unfree)
                facts.push("unfree");
            if (info.broken)
                facts.push("broken");
            if (listed)
                facts.push("in home.nix");
        }
        const parts = [current.version];
        if (!infoLoaded)
            parts.push("checking…");
        // The versions are those of the index: say so when it is old
        if (ready && Date.now() / 1000 - indexTime > 14 * 86400)
            parts.push("index built " + age(indexTime));
        const acts = [
            {
                "name": "Try it in a shell  ↵",
                "id": "shell"
            }
        ];
        if (info.mainProgram)
            acts.push({
                "name": "Run " + info.mainProgram + "  Ctrl ↵",
                "id": "run"
            });
        acts.push({
            "name": "Copy the name  ⇧↵",
            "id": "copy"
        });
        if (info.homepage)
            acts.push({
                "name": "Open the homepage",
                "id": "home"
            });
        if (infoLoaded && !listed)
            acts.push({
                "name": addArmed ? "Press again to add it to home.nix" : "Add to home.nix",
                "id": "add"
            });
        return {
            "kicker": "Package  ·  nixpkgs " + refShort,
            "name": current.attr,
            "meta": message !== "" ? message : parts.filter(p => p).join("  ·  "),
            "tags": facts,
            "body": info.longDescription || current.desc,
            "actions": acts
        };
    }

    // ---- Helpers --------------------------------------------------------
    function grouped(n: int): string {
        return String(n).replace(/\B(?=(\d{3})+(?!\d))/g, ",");
    }

    function age(sec: real): string {
        const d = Math.max(0, Date.now() / 1000 - sec);
        if (d < 3600)
            return Math.max(1, Math.round(d / 60)) + " min ago";
        if (d < 86400)
            return Math.round(d / 3600) + " h ago";
        const days = Math.round(d / 86400);
        return days + (days === 1 ? " day ago" : " days ago");
    }

    function say(text: string): void {
        message = text;
        messageTimer.restart();
    }

    // ---- Search ---------------------------------------------------------
    property string ranQuery: ""
    property bool again: false

    // What to look up ("" clears). The search runs a moment after the last change.
    function setQuery(q: string): void {
        if (q === query)
            return;
        query = q;
        if (q === "") {
            results = [];
            resultsFor = "";
            again = false;
            return;
        }
        searchTimer.restart();
    }

    function runSearch(): void {
        if (!ready || query === "")
            return;
        if (searchProc.running) {
            again = true;
            return;
        }
        searching = true;
        ranQuery = query;
        searchProc.running = true;
    }

    function onSearch(text: string): void {
        const rows = [];
        for (const line of text.split("\n")) {
            const f = line.split("\t");
            if (f.length >= 2 && f[0] !== "")
                rows.push({
                    "attr": f[0],
                    "version": f[1],
                    "desc": f[2] || ""
                });
        }
        searching = false;
        // The query moved on while this ran: look again, show nothing stale as the answer
        if (again || ranQuery !== query) {
            again = false;
            runSearch();
            return;
        }
        results = rows;
        resultsFor = ranQuery;
    }

    // ---- Details --------------------------------------------------------
    property string infoFor: ""
    property bool infoDirty: false

    // The launcher is on this package ("" = on none)
    function select(attr: string): void {
        if (attr === selected)
            return;
        selected = attr;
        addArmed = false;
        infoTimer.stop();
        const hit = attr !== "" ? cache[attr] : undefined;
        info = hit ? hit.info : ({});
        listed = hit ? hit.listed : false;
        infoLoaded = hit !== undefined;
        if (attr !== "" && !hit)
            infoTimer.restart();
    }

    function loadInfo(): void {
        if (infoProc.running) {
            infoDirty = true;
            return;
        }
        infoFor = selected;
        infoProc.running = true;
    }

    function onInfo(text: string): void {
        const lines = text.split("\n");
        const isListed = lines.length > 0 && lines[0].trim() === "listed=1";
        let meta = ({});
        try {
            meta = JSON.parse(lines.slice(1).join("").trim() || "{}");
        } catch (e) {}
        // An answer that is not one (nix failed) is not kept: the next look tries again
        if (Object.keys(meta).length > 0)
            cache[infoFor] = {
                "info": meta,
                "listed": isListed
            };
        if (infoFor === selected) {
            info = meta;
            listed = isListed;
            infoLoaded = true;
        }
        if (infoDirty || infoFor !== selected) {
            infoDirty = false;
            if (selected !== "" && !cache[selected])
                loadInfo();
        }
    }

    // ---- Actions --------------------------------------------------------
    // A throwaway shell with the package, in a terminal
    function tryShell(attr: string): void {
        if (attr !== "")
            Quickshell.execDetached([Config.terminal, "-e", "env", "NIXPKGS_ALLOW_UNFREE=1", "nix", "shell", "--impure", flakeRef + "#" + attr]);
    }

    // The package's main program, in a terminal
    function tryRun(attr: string): void {
        if (attr !== "")
            Quickshell.execDetached([Config.terminal, "-e", "env", "NIXPKGS_ALLOW_UNFREE=1", "nix", "run", "--impure", flakeRef + "#" + attr]);
    }

    function copy(text: string): void {
        Quickshell.execDetached(["wl-copy", text]);
        say("Copied " + text);
    }

    function openHomepage(): void {
        if (info.homepage)
            Quickshell.execDetached(["xdg-open", info.homepage]);
    }

    // Two presses: the first arms, the second edits home.nix
    function addToHome(): void {
        if (selected === "" || listed || addProc.running)
            return;
        if (!addArmed) {
            addArmed = true;
            armTimer.restart();
            return;
        }
        addArmed = false;
        addFor = selected;
        addProc.running = true;
    }

    property string addFor: ""

    // A line of the card was chosen (see `card`). True when the launcher should close.
    function act(id: string): bool {
        if (id === "shell") {
            tryShell(selected);
        } else if (id === "run") {
            tryRun(selected);
        } else if (id === "home") {
            openHomepage();
        } else if (id === "copy") {
            copy(selected);
            return false;
        } else if (id === "add") {
            addToHome();
            return false;
        } else if (id === "build") {
            buildIndex();
            return false;
        }
        return true;
    }

    // ---- The index ------------------------------------------------------
    function refreshStatus(): void {
        statusProc.running = true;
    }

    function buildIndex(): void {
        if (building)
            return;
        building = true;
        buildNote = "Starting…";
        buildProc.running = true;
    }

    Component.onCompleted: refreshStatus()

    Timer {
        id: searchTimer

        interval: 180
        onTriggered: root.runSearch()
    }
    // A pause before a package's details are looked up: moving down a list passes many rows
    Timer {
        id: infoTimer

        interval: 250
        onTriggered: root.loadInfo()
    }
    Timer {
        id: armTimer

        interval: 4000
        onTriggered: root.addArmed = false
    }
    Timer {
        id: messageTimer

        interval: 6000
        onTriggered: root.message = ""
    }

    Process {
        id: statusProc

        command: ["bash", Quickshell.shellPath("nixsearch/status.sh"), root.dir]
        stdout: StdioCollector {
            onStreamFinished: {
                const f = text.trim().split("\t");
                if (f.length >= 2) {
                    root.indexCount = parseInt(f[0]) || 0;
                    root.indexTime = parseInt(f[1]) || 0;
                    root.ref = f[2] || "";
                    if (root.query !== "")
                        root.runSearch();
                }
            }
        }
    }

    Process {
        id: buildProc

        command: ["bash", Quickshell.shellPath("nixsearch/index.sh"), Config.flakeDir, root.dir]
        stdout: SplitParser {
            onRead: data => root.buildNote = data
        }
        onExited: (exitCode, exitStatus) => {
            root.building = false;
            if (exitCode === 0)
                root.refreshStatus();
            else
                root.say("Indexing failed: " + root.buildNote);
        }
    }

    Process {
        id: searchProc

        command: ["bash", Quickshell.shellPath("nixsearch/search.sh"), root.dir + "/index.tsv", root.ranQuery]
        stdout: StdioCollector {
            onStreamFinished: root.onSearch(text)
        }
    }

    Process {
        id: infoProc

        command: ["bash", Quickshell.shellPath("nixsearch/info.sh"), root.flakeRef, root.infoFor, Config.homeFile]
        stdout: StdioCollector {
            onStreamFinished: root.onInfo(text)
        }
    }

    Process {
        id: addProc

        command: ["bash", Quickshell.shellPath("nixsearch/addpkg.sh"), Config.homeFile, root.addFor]
        stdout: StdioCollector {
            onStreamFinished: {
                root.say(text.trim());
                // It is in home.nix now: what was known of it is out of date
                delete root.cache[root.addFor];
                root.loadInfo();
            }
        }
    }
}
