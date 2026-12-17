pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// The Wi-Fi manager behind the network tab: the networks in range, joining one,
// dropping it, the radio. (`Network` is the bar's own always-on check of what is
// connected; this one only works while a surface is open or while you act.)
//
// It talks to NetworkManager through `nmcli`. It does not poll: the list is read
// when the tab opens, after a scan and after every action, and the bar's `Network`
// is told to look again whenever the connection may have changed.

Singleton {
    id: root

    // [{ ssid, signal (0..100), secure, inUse, saved }], the one in use first and then
    // the strongest
    property var networks: []
    // What the list said last time, to tell when nothing changed
    property string listSig: ""
    property bool radioOn: true
    // The wifi interface (wlan0...), which Disconnect needs
    property string device: ""
    // Its IPv4 address
    property string address: ""
    property bool scanning: false

    // A surface that shows the list sets this while it is open
    property bool watching: false

    // The network being joined, and the one whose password is being asked for
    property string pending: ""
    property string asking: ""
    // The last failure, and the network it belongs to
    property string error: ""
    property string errorFor: ""

    readonly property var current: networks.find(n => n.inUse) ?? null
    readonly property bool working: pending !== "" || actProc.running
    readonly property string status: {
        if (actProc.running && actProc.kind === "radio")
            return radioOn ? "Turning off…" : "Turning on…";
        if (pending !== "")
            return "Connecting…";
        if (actProc.running && actProc.kind === "disconnect")
            return "Disconnecting…";
        if (scanning)
            return "Scanning…";
        if (!radioOn)
            return "Off";
        return current ? current.signal + "%" : "Not connected";
    }

    // nmcli escapes ":" and "\" in names with a backslash
    function unesc(s: string): string {
        return s.replace(/\\(.)/g, "$1");
    }

    // Input: four nmcli outputs, each ended by a line with "---":
    //   *:78:WPA2:MyNetwork        IN-USE:SIGNAL:SECURITY:SSID, per access point
    //   MyNetwork:802-11-wireless  NAME:TYPE, per saved connection
    //   enabled                    the wifi radio
    //   wlan0:wifi                 DEVICE:TYPE, per device
    function parseList(raw: string): void {
        const found = new Map();
        const known = [];
        let radio = radioOn;
        let dev = "";
        let ip = "";
        let section = 0;

        for (const line of raw.split("\n")) {
            if (line === "---") {
                section++;
                continue;
            }
            if (line === "")
                continue;
            if (section === 0) {
                const m = line.match(/^([* ]?):(\d+):([^:]*):(\d*)[^:]*:(.*)$/);
                const ssid = m ? unesc(m[5]) : "";
                if (ssid === "")
                    continue;
                // The same network seen through several access points is one row:
                // the strongest signal, and in use if any of them is
                const n = found.get(ssid) ?? {
                    "ssid": ssid,
                    "signal": 0,
                    "secure": false,
                    "inUse": false,
                    "saved": false
                };
                n.signal = Math.max(n.signal, parseInt(m[2]));
                n.secure = n.secure || (m[3] !== "" && m[3] !== "--");
                n.inUse = n.inUse || m[1] === "*";
                // Band and security of the access point in use, else of any
                if (m[1] === "*" || !n.freq) {
                    n.freq = Number(m[4]);
                    n.security = m[3] === "--" ? "" : m[3];
                }
                found.set(ssid, n);
            } else if (section === 1) {
                const m = line.match(/^(.*):([^:]*)$/);
                if (m && m[2] === "802-11-wireless")
                    known.push(unesc(m[1]));
            } else if (section === 2) {
                radio = line.trim() === "enabled";
            } else if (section === 3) {
                const f = line.split(":");
                if (f[1] === "wifi" && dev === "")
                    dev = f[0];
            } else if (section === 4) {
                // "3: wlan0    inet 192.168.1.5/24 ..."
                const f = line.trim().split(/\s+/);
                if (f[1] === dev)
                    ip = f[3].split("/")[0];
            }
        }

        const list = Array.from(found.values());
        for (const n of list)
            n.saved = known.includes(n.ssid);
        list.sort((a, b) => (b.inUse - a.inUse) || (b.signal - a.signal));
        // Same list as before (a refresh after an action, a scan that found nothing
        // new): keep it, so the rows are not rebuilt for nothing
        const sig = JSON.stringify(list);
        if (sig !== listSig) {
            listSig = sig;
            networks = list;
        }
        radioOn = radio;
        device = dev;
        address = ip;
    }

    // Read the list again. Not while a password is being typed: a new list rebuilds
    // the rows, and the field would lose its place.
    function refresh(): void {
        if (asking === "" && !listProc.running)
            listProc.running = true;
    }

    function scan(): void {
        if (scanning || !radioOn)
            return;
        scanning = true;
        scanProc.running = true;
        // A scan takes a few seconds to come back
        settle.restart();
    }

    // Run `nmcli <args>` and report how it went. The shell prints the exit code on
    // the first line and everything nmcli said after it, so one stream carries both
    // and nothing can arrive out of order. The arguments are passed as words
    // ("$@"), never glued into a command line, so a network called `"; reboot` is
    // only a name.
    function run(kind: string, args: var): void {
        if (actProc.running)
            return;
        actProc.kind = kind;
        actProc.command = ["sh", "-c", "out=$(nmcli \"$@\" 2>&1); echo \"$?\"; echo \"$out\"", "sh"].concat(args);
        actProc.running = true;
    }

    // Join a network. A saved one is brought up as it is; otherwise nmcli makes a
    // new connection, with the password if one was typed. `-w 20` gives up after 20
    // seconds instead of nmcli's default 90.
    function join(n: var, password: string): void {
        if (working)
            return;
        error = "";
        errorFor = "";
        pending = n.ssid;
        actProc.ssid = n.ssid;
        // A failed new connection leaves a profile behind, which is removed
        actProc.fresh = !n.saved;
        if (n.saved && !password)
            run("connect", ["-w", "20", "connection", "up", "id", n.ssid]);
        else
            run("connect", ["-w", "20", "device", "wifi", "connect", n.ssid].concat(password ? ["password", password] : []));
    }

    // Join the network whose password is being asked for
    function joinAsked(password: string): void {
        const n = networks.find(x => x.ssid === asking);
        if (n && password !== "")
            join(n, password);
    }

    function drop(): void {
        if (device !== "")
            run("disconnect", ["device", "disconnect", device]);
    }

    function toggleRadio(): void {
        error = "";
        errorFor = "";
        run("radio", ["radio", "wifi", radioOn ? "off" : "on"]);
    }

    // Forget a saved network (its profile and password)
    function forget(ssid: string): void {
        if (ssid === "")
            return;
        error = "";
        errorFor = "";
        run("forget", ["connection", "delete", "id", ssid]);
    }

    // The full editor (saved networks, static addresses, hidden networks ...)
    function openSettings(): void {
        Quickshell.execDetached(Config.networkEditor);
    }

    // A click on a row: a saved or open network just joins; a new locked one asks
    // for its password first
    function pick(n: var): void {
        if (working || n.inUse)
            return;
        error = "";
        errorFor = "";
        if (n.saved || !n.secure) {
            asking = "";
            join(n, "");
        } else {
            asking = asking === n.ssid ? "" : n.ssid;
        }
    }

    // nmcli finished an action (see run)
    function actionDone(raw: string): void {
        const nl = raw.indexOf("\n");
        const code = parseInt(nl < 0 ? raw : raw.slice(0, nl));
        const msg = nl < 0 ? "" : raw.slice(nl + 1).trim();

        if (actProc.kind === "connect") {
            const ssid = pending;
            pending = "";
            if (code === 0) {
                asking = "";
            } else {
                errorFor = ssid;
                const refused = /secrets|password|auth/i.test(msg);
                error = refused ? "Wrong password" : (msg.replace(/^Error:\s*/, "").split("\n")[0] || "Could not connect");
                if (actProc.fresh)
                    Quickshell.execDetached(["nmcli", "connection", "delete", "id", ssid]);
            }
        } else if (actProc.kind === "radio") {
            if (code === 0) {
                radioOn = !radioOn;
                if (radioOn)
                    scan();
            } else {
                error = msg.replace(/^Error:\s*/, "").split("\n")[0] || "Could not switch Wi-Fi";
            }
        } else if (actProc.kind === "forget" && code !== 0) {
            error = msg.replace(/^Error:\s*/, "").split("\n")[0] || "Could not forget it";
        }
        refresh();
        Network.refresh();
        // A saved network whose password was changed: ask for the new one (after
        // the refresh, which holds off while a password is being asked for)
        if (actProc.kind === "connect" && code !== 0 && !actProc.fresh && errorFor !== "" && error === "Wrong password")
            asking = errorFor;
    }

    onWatchingChanged: {
        asking = "";
        if (watching) {
            error = "";
            errorFor = "";
            refresh();
            // Look at the bar's connection again now rather than at its next check
            Network.refresh();
        }
    }

    Process {
        id: listProc

        // The four nmcli calls run side by side (each one is a round trip to
        // NetworkManager), then their answers are printed in the order parseList
        // expects.
        command: ["sh", "-c", `
            d=$(mktemp -d) || exit 1
            nmcli -t -f IN-USE,SIGNAL,SECURITY,FREQ,SSID device wifi list --rescan no >"$d/1" 2>/dev/null &
            nmcli -t -f NAME,TYPE connection show >"$d/2" 2>/dev/null &
            nmcli radio wifi >"$d/3" 2>/dev/null &
            nmcli -t -f DEVICE,TYPE device >"$d/4" 2>/dev/null &
            ip -4 -o addr show >"$d/5" 2>/dev/null &
            wait
            cat "$d/1"
            echo ---
            cat "$d/2"
            echo ---
            cat "$d/3"
            echo ---
            cat "$d/4"
            echo ---
            cat "$d/5"
            rm -rf "$d"
        `]

        stdout: StdioCollector {
            onStreamFinished: root.parseList(text)
        }
    }

    Process {
        id: scanProc

        command: ["nmcli", "device", "wifi", "rescan"]
    }

    // Join, drop or switch the radio (see run). `ssid` and `fresh` remember what a
    // connect was for, to report on it when it ends.
    Process {
        id: actProc

        property string kind: ""
        property string ssid: ""
        property bool fresh: false

        stdout: StdioCollector {
            onStreamFinished: root.actionDone(text)
        }
    }

    // The scan has had time: show what it found
    Timer {
        id: settle

        interval: 3000
        onTriggered: {
            root.scanning = false;
            root.refresh();
        }
    }
}
