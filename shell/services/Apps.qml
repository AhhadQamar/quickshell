pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Installed apps for the launcher: the index, the ranking of a query, how often each
// app was started (the tie-break), and starting one. A sum typed as the query is
// answered by Calc. No visuals.

Singleton {
    id: root

    property string query: ""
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

    // Where a search that found no app can go instead
    readonly property string searchUrl: "https://duckduckgo.com/?q="

    // What the launcher lists: the apps found. When nothing matches, one row that searches the
    // web for what was typed, so what Enter will do is on screen before it is pressed.
    readonly property var rows: {
        const q = query.trim();
        if (results.length > 0 || q === "" || calcResult !== "" || apps.length === 0)
            return results;
        return [
            {
                "web": true,
                "name": "Search the web for “" + q + "”",
                "id": "web-search"
            }
        ];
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
        const q = query.toLowerCase().trim();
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
        if (entry.web)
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

    function launch(entry): void {
        if (!entry)
            return;
        // The web row (a click on it)
        if (entry.web) {
            activate(null, false);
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
    // Enter. A sum is copied, an app is started. With no app to start, the text typed is
    // searched on the web, or (`asCommand`, Shift+Enter) run as a command.
    function activate(entry, asCommand): void {
        const text = query.trim();
        if (calcResult !== "") {
            Quickshell.execDetached(["wl-copy", calcResult]);
        } else if (entry && !entry.web) {
            launch(entry);
            return;
        } else if (text === "") {
            return;
        } else if (asCommand) {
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
