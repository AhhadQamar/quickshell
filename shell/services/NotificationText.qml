pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Services.Notifications
import qs.core

// What is in a notification: plain text, previews, links, codes, icons, ages.
// Pure helpers; NotificationServer.qml holds the state.

Singleton {
    // Notification text is rendered by whatever shows it, and it comes from
    // other programs, so keep only the words: no tags, no entities.
    function plain(t) {
        // Blank-line runs are squeezed too: they would eat the few lines the
        // readout has
        return String(t).replace(/<[^>]*>/g, "").replace(/&nbsp;/g, " ").replace(/&lt;/g, "<").replace(/&gt;/g, ">").replace(/&quot;/g, "\"").replace(/&#39;|&apos;/g, "'").replace(/&amp;/g, "&").replace(/\r\n?/g, "\n").replace(/\n{3,}/g, "\n\n").trim();
    }

    // At most `n` characters, with an ellipsis when it was cut. Counts code
    // points, so an emoji is never split in half.
    function clip(t, n) {
        const a = Array.from(String(t));
        return a.length > n ? a.slice(0, n - 1).join("") + "\u2026" : String(t);
    }

    // First letter of an app's name for the letter badge (a whole emoji or
    // other astral character, not half a surrogate pair)
    function initial(name) {
        const a = Array.from(String(name));
        return a.length > 0 ? a[0].toUpperCase() : "?";
    }

    // A one-time code in the text ("Your code is 482913"), "" when there is none
    function codeOf(e) {
        const t = String(e.summary) + " " + String(e.body);
        let m = /(?:code|otp|pin|passcode|verification|password|token|one[- ]time)\D{0,30}?\b(\d{4,8})\b/i.exec(t);
        if (m)
            return m[1];
        m = /\b(\d{4,8})\b(?=\D{0,24}(?:is your|is the|as your|code|otp|verification))/i.exec(t);
        return m ? m[1] : "";
    }

    // The first link in the text, "" when there is none
    function linkOf(e) {
        const m = /(https?:\/\/[^\s<>"')\]]+)/.exec(String(e.body) + " " + String(e.summary));
        return m ? m[1].replace(/[.,;:!?]+$/, "") : "";
    }

    // Icon to show for an entry: its picture, else its app icon, else the icon
    // of the app's desktop entry, else one named after the app, else ""
    // (the letter badge). Names the icon theme does not have are skipped, so
    // an app that sends a bad icon name still gets its real icon.
    function iconSource(entry) {
        if (entry.image !== "")
            return entry.image;
        return appIconSource(entry);
    }

    // The same without the notification's picture: what to show when there is
    // none, or when the picture will not load any more (the app took the
    // notification back and its image went with it). Worked out once per
    // entry (see onNotification): the icon theme is searched a few times
    // for it, and the centre asks for every entry whenever the list changes.
    function appIconSource(entry) {
        if (entry.iconApp !== undefined)
            return entry.iconApp;
        const i = entry.appIcon;
        if (i !== "" && i.charAt(0) === "/")
            return "file://" + i;
        const names = [i, entry.desktopIcon, String(entry.appName).toLowerCase(), String(entry.desktopEntry).toLowerCase()];
        for (const n of names) {
            if (n && n !== "") {
                const p = Quickshell.iconPath(n, true);
                if (p !== "")
                    return p;
            }
        }
        return "";
    }

    // The icon a desktop entry (or an app's name) maps to, "" when unknown
    function desktopIcon(id, appName) {
        for (const k of [id, appName]) {
            if (k && k !== "") {
                const d = DesktopEntries.heuristicLookup(k);
                if (d && d.icon)
                    return d.icon;
            }
        }
        return "";
    }

    // "now", "5m", "3h", "2d". Pass a ticking clock date as `now` to keep it fresh.
    function ago(ts, now) {
        const s = Math.max(0, Math.round((Number(now) - ts) / 1000));
        if (s < 60)
            return "now";
        const m = Math.floor(s / 60);
        if (m < 60)
            return m + "m";
        const h = Math.floor(m / 60);
        return h < 24 ? h + "h" : Math.floor(h / 24) + "d";
    }

    // A list of notifications grouped by app, apps in the order of their newest: for each app
    // a { header: true, key, appName, count } row, then its notifications
    function groupByApp(list) {
        const order = [];
        // No prototype: an app called "constructor" must not collide with Object's members
        const by = Object.create(null);
        for (const n of list) {
            if (by[n.appName] === undefined) {
                by[n.appName] = [];
                order.push(n.appName);
            }
            by[n.appName].push(n);
        }
        const out = [];
        for (const name of order) {
            out.push({
                "header": true,
                "key": "h:" + name,
                "appName": name,
                "count": by[name].length
            });
            for (const n of by[name])
                out.push(n);
        }
        return out;
    }

    // What the app sent, as an entry keeps it
    function contentOf(notif) {
        const c = {
            "appName": notif.appName || "Unknown",
            "appIcon": notif.appIcon || "",
            "desktopEntry": notif.desktopEntry || "",
            "desktopIcon": desktopIcon(notif.desktopEntry, notif.appName),
            // Capped: a mail client can send a whole message, and every
            // entry is kept (and laid out) while it is in the log
            "summary": clip(plain(notif.summary || ""), 300),
            "body": clip(plain(notif.body || ""), 4000),
            "urgency": notif.urgency,
            "critical": notif.urgency === NotificationUrgency.Critical,
            "image": notif.image || "",
            "actions": (notif.actions || []).map(a => ({
                        "id": a.identifier,
                        "text": a.text
                    })),
            "expire": notif.expireTimeout
        };
        c.iconApp = appIconSource(c);
        return c;
    }

    // The notification panel's keys, for its "?" sheet
    readonly property var shortcuts: [
        Nav.rowUpDown("Choose a notification"),
        {
            "k": ["Del"],
            "d": "Dismiss it, or its folded block (also X)"
        },
        {
            "k": ["Shift", "Del"],
            "d": "Dismiss its whole app (also X)"
        },
        {
            "k": ["↵"],
            "d": "Its main action, or open its link"
        },
        {
            "k": ["Space"],
            "d": "Show its whole text"
        },
        {
            "k": ["E"],
            "d": "Show all of an app's, or only the newest"
        },
        {
            "k": ["Y"],
            "d": "Copy the code in it"
        },
        {
            "k": ["O"],
            "d": "Open the link in it"
        },
        {
            "k": ["Z"],
            "d": "Snooze it for an hour"
        },
        {
            "k": ["D", "T"],
            "d": "Do not disturb on / off, or for a while"
        },
        {
            "k": ["C"],
            "d": "Clear all (press twice)"
        },
        {
            "k": ["Esc"],
            "d": "Close"
        }
    ]
}
