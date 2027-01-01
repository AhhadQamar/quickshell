pragma Singleton
import QtQuick
import Quickshell

// What a clipboard entry is, and what can be done to its text. Pure functions: nothing here
// touches the system, so they can be tried on their own.
Singleton {
    id: root

    // The words for each kind of entry
    readonly property var kindLabels: ({
            "text": "Text",
            "link": "Link",
            "path": "Path",
            "color": "Colour",
            "image": "Image",
            "secret": "Secret"
        })
    // The filters of the clipboard panel, in the order the arrow keys step through them
    readonly property var filters: [
        {
            "id": "all",
            "label": "All"
        },
        {
            "id": "text",
            "label": "Text"
        },
        {
            "id": "link",
            "label": "Links"
        },
        {
            "id": "image",
            "label": "Images"
        },
        {
            "id": "pinned",
            "label": "Pinned"
        }
    ]
    // Query parameters that only track you: "clean link" drops them
    readonly property var trackingParams: /^(utm_[a-z_]+|fbclid|gclid|dclid|msclkid|mc_eid|mc_cid|igshid|ref_src|spm|yclid|_hsenc|_hsmi|vero_id|oly_enc_id|oly_anon_id)$/i

    // Things that are plainly a secret (a key block, a token with a known prefix, a JWT)
    // are hidden until you ask to see them. Nothing is guessed from how random a string
    // looks: a hash or an id is not a secret.
    function looksSecret(t: string): bool {
        if (t.length < 8 || t.length > 8192)
            return false;
        if (/-----BEGIN [A-Z ]*PRIVATE KEY-----/.test(t))
            return true;
        const one = t.trim();
        if (/\s/.test(one))
            return false;
        if (/^(ghp_|gho_|ghu_|ghs_|github_pat_|glpat-|sk-|sk_live_|rk_live_|xox[baprs]-|AKIA|ASIA|AIza|ya29\.|hf_|npm_|pypi-)[A-Za-z0-9_\-\.]{10,}$/.test(one))
            return true;
        return /^eyJ[A-Za-z0-9_-]{5,}\.[A-Za-z0-9_-]{5,}\.[A-Za-z0-9_-]*$/.test(one);
    }

    function kindOf(text: string, binary: bool): string {
        if (binary)
            return "image";
        const t = String(text).trim();
        if (t === "")
            return "text";
        if (looksSecret(t))
            return "secret";
        if (t.indexOf("\n") >= 0)
            return "text";
        if (/^#(?:[0-9a-fA-F]{3}|[0-9a-fA-F]{6})$/.test(t))
            return "color";
        if (/^(?:https?|ftp|magnet):\S+$/i.test(t))
            return "link";
        if (t.length > 1 && /^(?:~|\/)\S*$/.test(t))
            return "path";
        return "text";
    }

    // "[[ binary data 1.2 MiB png 1920x1080 ]]" -> [format, size, dimensions]
    function imageMeta(preview: string): var {
        const m = /\[\[ binary data (\S+ \S+) (\S+) (\S+) \]\]/.exec(preview);
        return m ? [m[2], m[1], m[3]] : ["", "", ""];
    }

    function mimeOf(e): string {
        return ({
                "png": "image/png",
                "jpg": "image/jpeg",
                "jpeg": "image/jpeg",
                "gif": "image/gif",
                "webp": "image/webp",
                "bmp": "image/bmp"
            })[e.imgFmt.toLowerCase()] || "";
    }

    function extOf(e): string {
        const f = e.imgFmt.toLowerCase();
        return f === "jpeg" ? "jpg" : (f !== "" ? f : "png");
    }

    // "org.mozilla.firefox" -> "Firefox"
    function appLabel(cls: string): string {
        if (!cls)
            return "";
        const last = String(cls).split(".").pop();
        return last.charAt(0).toUpperCase() + last.slice(1);
    }

    // `t` in seconds since 1970
    function ago(t: real): string {
        if (!t)
            return "";
        const s = Math.max(0, Date.now() / 1000 - t);
        if (s < 45)
            return "now";
        if (s < 3600)
            return Math.round(s / 60) + "m";
        if (s < 86400)
            return Math.round(s / 3600) + "h";
        if (s < 172800)
            return "yesterday";
        return Math.floor(s / 86400) + "d";
    }

    // What the panel says about an entry, as [{ name, value }]; `text` is its whole text once
    // it has loaded, else ""
    function factsFor(e, text: string): var {
        if (!e)
            return [];
        const lines = text.split("\n").length;
        const age = ago(e.t);
        return [
            ["Pixels", e.kind === "image" ? e.imgDims : ""],
            ["Size", e.kind === "image" ? e.imgSize : ""],
            ["Length", e.kind !== "text" || text === "" ? "" : (lines > 1 ? lines + " lines" : text.length + " characters")],
            ["From", e.app === "Pinned" ? "" : e.app],
            ["Copied", age === "" || age === "now" || age === "yesterday" ? age : age + " ago"]
        ].filter(f => f[1] !== "").map(f => ({
                    "name": f[0],
                    "value": f[1]
                }))
    }

    // The day heading for each entry of a list: "Today", "Yesterday" or "Earlier". One with no
    // time (copied while the shell was not watching) goes with its neighbour.
    function daysOf(list): var {
        const midnight = new Date().setHours(0, 0, 0, 0);
        const day = t => {
            const back = Math.round((midnight - new Date(t * 1000).setHours(0, 0, 0, 0)) / 86400000);
            return back <= 0 ? "Today" : (back === 1 ? "Yesterday" : "Earlier");
        };
        const first = list.find(e => e.t > 0);
        let last = first ? day(first.t) : "Earlier";
        return list.map(e => last = e.t > 0 ? day(e.t) : last);
    }

    function oneLine(t: string): string {
        return String(t).replace(/\s+/g, " ").trim();
    }

    function expandPath(p: string, home: string): string {
        const t = String(p).trim();
        return t.indexOf("~") === 0 ? home + t.slice(1) : t;
    }

    function cleanLink(url: string): string {
        const h = url.indexOf("#");
        const frag = h >= 0 ? url.slice(h) : "";
        const base = h >= 0 ? url.slice(0, h) : url;
        const q = base.indexOf("?");
        if (q < 0)
            return url;
        const keep = base.slice(q + 1).split("&").filter(p => p !== "" && !trackingParams.test(p.split("=")[0]));
        return base.slice(0, q) + (keep.length > 0 ? "?" + keep.join("&") : "") + frag;
    }

    function colorAs(kind: string, text: string): string {
        const c = Qt.color(text.trim());
        if (kind === "rgb")
            return "rgb(" + Math.round(c.r * 255) + ", " + Math.round(c.g * 255) + ", " + Math.round(c.b * 255) + ")";
        if (kind === "hsl") {
            const h = c.hslHue < 0 ? 0 : c.hslHue;
            return "hsl(" + Math.round(h * 360) + ", " + Math.round(c.hslSaturation * 100) + "%, " + Math.round(c.hslLightness * 100) + "%)";
        }
        return String(c);
    }

    // The text an action turns `text` into; null for an action that is not a text change
    function transform(id: string, text: string): var {
        switch (id) {
        case "clean":
            return cleanLink(text.trim());
        case "oneline":
            return oneLine(text);
        case "trim":
            return text.trim();
        case "upper":
            return text.toUpperCase();
        case "lower":
            return text.toLowerCase();
        case "hex":
        case "rgb":
        case "hsl":
            return colorAs(id, text);
        }
        return null;
    }

    // What an entry offers besides copying it: [{ id, label }]
    function actionsFor(e): var {
        if (!e)
            return [];
        const a = (id, label) => ({
                "id": id,
                "label": label
            });
        switch (e.kind) {
        case "link":
            return [a("open", "Open"), a("clean", "Clean link")];
        case "path":
            return [a("open", "Open"), a("folder", "Show folder")];
        case "color":
            return [a("hex", "hex"), a("rgb", "rgb()"), a("hsl", "hsl()")];
        case "image":
            return [a("save", "Save"), a("open", "Open")];
        case "secret":
            return [];
        }
        return [a("oneline", "One line"), a("trim", "Trim"), a("upper", "UPPER"), a("lower", "lower")];
    }
}
