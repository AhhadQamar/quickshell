pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland

// Installed apps for the launcher: the index, the ranking of a query, how often each
// app was started (the tie-break), and starting one. A sum typed as the query is
// answered by Calc. A query that starts with "pkg " (or "nix ") searches the nixpkgs
// index instead (services/Pkgs), and so does one that no app matches. No visuals.

Singleton {
    id: root

    property string query: ""
    // Text the launcher starts with the next time it opens (the pkgsearch bind sets "pkg ")
    property string seed: ""
    property var counts: ({})

    // Debug: how many desktop entries the launcher can see (0 = DesktopEntries is empty)
    onAppsChanged: console.log("Apps: " + apps.length + " desktop entries indexed")

    readonly property string countsPath: Config.cacheDir + "/launcher-counts.json"

    // One entry per name, hidden ones left out
    readonly property var apps: {
        const seen = {};
        const out = [];
        const all = DesktopEntries.applications.values;
        for (let i = 0; i < all.length; i++) {
            const a = all[i];
            const key = (a.name || "").toLowerCase();
            if (a.noDisplay || key === "" || seen[key])
                continue;
            seen[key] = true;
            out.push(a);
        }
        return out;
    }

    // The lower-case fields each app is searched by, in the same order as `apps`
    readonly property var index: apps.map(function (e) {
        let kw = "";
        try {
            kw = Array.prototype.join.call(e.keywords || [], " ").toLowerCase();
        } catch (err) {}
        return {
            "name": (e.name || "").toLowerCase(),
            "gen": (e.genericName || "").toLowerCase(),
            "kw": kw,
            "id": (e.id || "").toLowerCase()
        };
    })

    // How many windows each app has open right now (desktop entry id -> count), read from
    // the windows the bar already tracks. It changes when a window opens or closes, not
    // with what is typed.
    readonly property var running: {
        const out = ({});
        const all = WindowTracker.snapshot.windows;
        for (const ws in all) {
            for (const w of all[ws]) {
                const e = WindowTracker.entryFor(w.cls);
                if (e)
                    out[e.id] = (out[e.id] || 0) + 1;
            }
        }
        return out;
    }

    // The text the launcher starts with, once: it asks when it opens
    function takeSeed(): string {
        const s = seed;
        seed = "";
        return s;
    }

    // A line of the package card was chosen: do it, and close the launcher when it is done
    function actOnCard(action): void {
        if (Pkgs.act(action.id))
            SurfaceState.close();
    }

    // Where a search that found no app can go instead
    readonly property string searchUrl: "https://duckduckgo.com/?q="

    // Does the query ask for packages ("pkg ripgrep"), and what is it without that word.
    // `needle` is also what a row's name is highlighted by.
    readonly property bool pkgMode: /^(pkg|nix)\s/i.test(query)
    readonly property string needle: pkgMode ? query.replace(/^(pkg|nix)\s+/i, "").trim() : query.trim()

    // What is looked up in the package index: after "pkg ", the rest; otherwise, when no app
    // matches, what was typed (it may be a package you do not have yet)
    readonly property string pkgWanted: pkgMode ? needle : (results.length === 0 && calcResult === "" && needle.length >= 2 ? needle : "")
    onPkgWantedChanged: Pkgs.setQuery(pkgWanted)

    readonly property var pkgRows: Pkgs.results.map(r => ({
                "pkg": true,
                "name": r.attr,
                "attr": r.attr,
                "version": r.version,
                "desc": r.desc,
                "id": "pkg:" + r.attr
            }))

    // What the launcher lists. Apps; with "pkg ", packages (or the one row that builds the
    // index); and when no app matches, the packages that do (the best few) and then a row
    // that searches the web. What Enter will do is always on screen before it is pressed.
    readonly property var rows: {
        const q = query.trim();
        if (pkgMode) {
            if (Pkgs.ready && needle !== "")
                return pkgRows;
            return [
                {
                    "index": true,
                    "name": Pkgs.building ? "Building the package index…" : (Pkgs.ready ? "Rebuild the package index" : "Build the package index"),
                    "id": "pkg-index"
                }
            ];
        }
        if (results.length > 0 || q === "" || calcResult !== "" || apps.length === 0)
            return results;
        const web = {
            "web": true,
            "name": "Search the web for “" + q + "”",
            "id": "web-search"
        };
        return (Pkgs.ready && Pkgs.resultsFor === pkgWanted ? pkgRows.slice(0, 6) : []).concat([web]);
    }

    // How much of the app list a search leaves (1 = all of it, or not a search of apps): the
    // lit part of the ruler above the field
    readonly property real share: query.trim() === "" || calcResult !== "" || pkgMode ? 1 : Math.max(0.05, results.length / Math.max(1, apps.length))

    // "12 packages"; a search of them stops at 80, so a full list says so
    function packagesText(n: int): string {
        return n >= 80 ? "80+ packages" : n + (n === 1 ? " package" : " packages");
    }

    // The count beside the field
    readonly property string countText: {
        if (calcResult !== "")
            return "";
        if (query.trim() === "")
            return apps.length + " apps";
        // After "pkg ": the packages found (nothing to count while the index row is up)
        if (pkgMode)
            return Pkgs.ready && needle !== "" ? packagesText(pkgRows.length) : "";
        // No app matches: the packages offered instead
        const offered = rows.filter(r => r.pkg).length;
        if (results.length === 0 && offered > 0)
            return packagesText(offered);
        return results.length + " / " + apps.length;
    }

    // Why the list is empty, when it is ("" = it is not, or nothing to say)
    readonly property string emptyNote: {
        if (rows.length > 0)
            return "";
        if (pkgMode)
            return Pkgs.searching ? "Searching…" : "No package matches";
        return apps.length === 0 ? "No apps found" : "";
    }

    // What a row is: "app", "web" or "pkg" (the package ones, and the one that builds the index)
    function kindOf(entry): string {
        return entry.web ? "web" : ((entry.pkg || entry.index) ? "pkg" : "app");
    }

    // The dim word after a row's name: a package's version
    function detailOf(entry): string {
        return entry.pkg ? (entry.version || "") : "";
    }

    // The line under an app's name: what kind of app it is, and whether it is open
    function metaOf(entry): string {
        if (!entry)
            return "";
        const parts = [];
        if (entry.genericName)
            parts.push(entry.genericName);
        if (entry.runInTerminal)
            parts.push("Runs in a terminal");
        const open = runningOf(entry);
        if (open > 0)
            parts.push(open === 1 ? "Running" : open + " windows open");
        return parts.join("  ·  ");
    }

    function runningOf(entry): int {
        return entry ? (running[entry.id] || 0) : 0;
    }

    readonly property string calcResult: {
        const v = Calc.evaluate(query);
        return isNaN(v) ? "" : Calc.format(v);
    }

    // Best first. An empty query lists every app, most used first.
    readonly property var results: {
        const q = query.toLowerCase().trim();
        const words = q.split(/\s+/).filter(w => w !== "");
        const list = [];
        for (let i = 0; i < apps.length; i++) {
            const rk = q === "" ? 0 : rank(index[i], q, words);
            if (rk < 0)
                continue;
            const n = counts[apps[i].id] || 0;
            // An app you start often moves up among the name matches (looser matches,
            // scored under 1, keep their place below them)
            list.push({
                "a": apps[i],
                "s": rk >= 1 ? rk + useBoost(n) : rk,
                "n": n
            });
        }
        list.sort((x, y) => (y.s - x.s) || (y.n - x.n) || x.a.name.localeCompare(y.a.name));
        return list.map(x => x.a);
    }

    // Fuzzy score of already lower-cased text against the query's words; -1 = no match
    function scoreWords(t, words): real {
        let total = 0;
        for (let i = 0; i < words.length; i++) {
            const s = Fuzzy.one(t, words[i]);
            if (s < 0)
                return -1;
            total += s;
        }
        return total;
    }

    // How much a count of starts adds to a name match: a little at first, 3 at most, so
    // a clearly better match still wins over a favourite
    function useBoost(n): real {
        return Math.min(3, Math.log(1 + n) * 0.6);
    }

    // Higher is better, -1 = no match. A name outranks the looser fields.
    function rank(f, q, words): real {
        const sc = scoreWords(f.name, words);
        if (sc >= 0)
            return 1 + sc + (f.name === q ? 100 : (f.name.indexOf(q) === 0 ? 40 : 0));
        if (f.gen !== "" && scoreWords(f.gen, words) >= 0)
            return 0.6;
        if (f.kw !== "" && scoreWords(f.kw, words) >= 0)
            return 0.5;
        if (scoreWords(f.id, words) >= 0)
            return 0.4;
        return -1;
    }

    function iconFor(entry): string {
        const i = entry ? entry.icon : "";
        if (!i)
            return Quickshell.iconPath("application-x-executable");
        if (i.charAt(0) === "/")
            return "file://" + i;
        return Quickshell.iconPath(i, "application-x-executable");
    }

    // `name` as StyledText with the letters the query matched in `color` (not bold: the
    // text must not change width as you type), so a row shows why it was found. Plain (but escaped) when nothing in the name matched,
    // or while the query is a sum.
    function highlight(name: string, color: string): string {
        const text = name ?? "";
        const hit = new Array(text.length).fill(false);
        const q = needle.toLowerCase();
        if (q !== "" && calcResult === "") {
            const t = text.toLowerCase();
            for (const w of q.split(/\s+/)) {
                if (w === "")
                    continue;
                const at = t.indexOf(w);
                if (at >= 0) {
                    // The word is in the name as it is typed
                    for (let i = at; i < at + w.length; i++)
                        hit[i] = true;
                } else {
                    // Not in one piece: the same walk Fuzzy.one scores, each letter after the last
                    const spots = [];
                    let from = 0;
                    for (let k = 0; k < w.length; k++) {
                        const p = t.indexOf(w.charAt(k), from);
                        if (p < 0) {
                            spots.length = 0;
                            break;
                        }
                        spots.push(p);
                        from = p + 1;
                    }
                    for (const p of spots)
                        hit[p] = true;
                }
            }
        }
        let out = "";
        let open = false;
        for (let i = 0; i < text.length; i++) {
            const c = text.charAt(i).replace("&", "&amp;").replace("<", "&lt;").replace(">", "&gt;");
            if (hit[i] && !open) {
                out += "<font color=\"" + color + "\">";
                open = true;
            } else if (!hit[i] && open) {
                out += "</font>";
                open = false;
            }
            out += c;
        }
        return open ? out + "</font>" : out;
    }

    // What kind of app it is, as up to three short words ("Browser", "Terminal"): the
    // desktop entry's categories, with the plumbing ones ("GTK", "X-...") left out
    readonly property var tagNames: ({
            "WebBrowser": "Browser",
            "TerminalEmulator": "Terminal",
            "AudioVideo": "Media",
            "Development": "Dev",
            "TextEditor": "Editor",
            "FileManager": "Files",
            "InstantMessaging": "Chat",
            "Network": "Network",
            "Utility": "Utility",
            "System": "System",
            "Game": "Game",
            "Graphics": "Graphics",
            "Office": "Office",
            "Settings": "Settings",
            "Audio": "Audio",
            "Video": "Video",
            "Music": "Music",
            "Player": "Player",
            "Science": "Science",
            "Education": "Education"
        })

    function tagsOf(entry): var {
        const raw = entry ? entry.categories : null;
        if (!raw)
            return [];
        const out = [];
        for (let i = 0; i < raw.length && out.length < 3; i++) {
            const name = tagNames[raw[i]];
            if (name && out.indexOf(name) < 0)
                out.push(name);
        }
        return out;
    }

    // A row's name as StyledText: an app's with the matched letters picked out, the web
    // row's as it is (what was typed may hold "<" or "&", so it is escaped)
    function markupOf(entry, color: string): string {
        if (entry.web || entry.index)
            return entry.name.replace(/&/g, "&amp;").replace(/</g, "&lt;").replace(/>/g, "&gt;");
        return highlight(entry.name, color);
    }

    // The extra things a desktop entry offers ("New private window"...), at most three
    function actionsOf(entry): var {
        const a = entry ? entry.actions : null;
        return a ? Array.prototype.slice.call(a, 0, 3) : [];
    }

    function launchAction(action): void {
        if (!action)
            return;
        action.execute();
        SurfaceState.close();
    }

    // Bring one of the app's open windows to the front, the next one each time there are several.
    // False when it found none to bring.
    function focusWindow(entry): bool {
        const mine = [];
        const all = WindowTracker.snapshot.windows;
        for (const ws in all) {
            for (const w of all[ws]) {
                const e = WindowTracker.entryFor(w.cls);
                if (e && e.id === entry.id)
                    mine.push(w);
            }
        }
        if (mine.length === 0)
            return false;
        // After the one in front, so a second press goes round the windows
        const at = mine.findIndex(w => w.focused);
        const w = mine[(at + 1) % mine.length];
        const address = String(w.address).replace(/^0x/, "");
        for (const t of Hyprland.toplevels.values) {
            if (t.address === address && t.wayland) {
                t.wayland.activate();
                return true;
            }
        }
        return false;
    }

    // `fresh` starts another copy even when the app is open
    function launch(entry, fresh): void {
        if (!entry)
            return;
        // The rows that are not apps (a click on one, or Alt+number)
        if (entry.web) {
            activate(null, false);
            return;
        }
        if (entry.pkg || entry.index) {
            activate(entry, false, false);
            return;
        }
        if (fresh !== true && runningOf(entry) > 0 && focusWindow(entry)) {
            SurfaceState.close();
            return;
        }
        const c = Object.assign({}, counts);
        c[entry.id] = (c[entry.id] || 0) + 1;
        counts = c;
        Quickshell.execDetached(["sh", "-c", 'mkdir -p "$(dirname "$2")" && printf %s "$1" > "$2"', "sh", JSON.stringify(c), countsPath]);
        if (entry.runInTerminal)
            Quickshell.execDetached([Config.terminal, "-e"].concat(Array.prototype.slice.call(entry.command)));
        else
            entry.execute();
        SurfaceState.close();
    }

    // Enter: copy a calculator answer, or start the app
    // Enter. A sum is copied, an app is started. A package is tried in a shell (Ctrl: its
    // program is run; Shift: its name is copied). With no app to start, what was typed is
    // searched on the web, or (Shift) run as a command.
    function activate(entry, shift, ctrl): void {
        const text = query.trim();
        if (calcResult !== "") {
            Quickshell.execDetached(["wl-copy", calcResult]);
        } else if (entry && entry.index) {
            Pkgs.buildIndex();
            return;
        } else if (entry && entry.pkg) {
            if (shift) {
                Pkgs.copy(entry.attr);
                return;
            }
            // Running needs the package's details (they say what its program is)
            if (ctrl && !(Pkgs.selected === entry.attr && Pkgs.info.mainProgram))
                return;
            if (ctrl)
                Pkgs.tryRun(entry.attr);
            else
                Pkgs.tryShell(entry.attr);
        } else if (entry && !entry.web && !shift) {
            launch(entry, ctrl);
            return;
        } else if (text === "") {
            return;
        } else if (shift) {
            Quickshell.execDetached(["sh", "-c", text]);
        } else {
            Quickshell.execDetached(["xdg-open", searchUrl + encodeURIComponent(text)]);
        }
        SurfaceState.close();
    }

    FileView {
        path: root.countsPath

        onLoaded: {
            try {
                root.counts = JSON.parse(text());
            } catch (e) {
                root.counts = ({});
            }
        }
    }
}
