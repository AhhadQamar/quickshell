pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// The connection in use, from nmcli every five seconds.
// "cameOnline" fires when the network returns, so a scheduled update check that
// failed while offline can run again (the updater connects to it).

Singleton {
    id: root

    property string kind: "none" // "wifi" | "ethernet" | "none"
    property int strength: 0
    property string label: ""
    // The radio is off (or blocked): there is a wifi device, and it is unavailable
    property bool wifiOff: false
    readonly property bool online: kind !== "none"

    signal cameOnline

    onKindChanged: if (kind !== "none")
        cameOnline()

    function refresh(): void {
        if (!proc.running)
            proc.running = true;
    }

    // Input is two outputs separated by a line with "---":
    //   wifi:connected            <- TYPE:STATE for every device
    //   ---
    //   *:78:MyNetwork            <- IN-USE:SIGNAL:SSID for every access point
    function parse(raw: string): void {
        const parts = raw.split("---");
        let wifi = false;
        let eth = false;
        let radioDown = false;

        const devices = (parts[0] || "").split("\n");
        for (let i = 0; i < devices.length; i++) {
            const f = devices[i].split(":");
            const connected = (f[1] || "").indexOf("connected") === 0;
            if (f[0] === "wifi" && connected)
                wifi = true;
            if (f[0] === "ethernet" && connected)
                eth = true;
            if (f[0] === "wifi" && f[1] === "unavailable")
                radioDown = true;
        }

        let signal = 0;
        let name = "";
        const aps = (parts[1] || "").split("\n");
        for (let i = 0; i < aps.length; i++) {
            // nmcli escapes ":" inside the SSID as "\:".
            const m = aps[i].match(/^\*:(\d+):(.*)$/);
            if (m) {
                signal = parseInt(m[1]);
                name = m[2].replace(/\\:/g, ":");
                break;
            }
        }

        kind = eth ? "ethernet" : (wifi ? "wifi" : "none");
        strength = signal;
        wifiOff = !eth && !wifi && radioDown;
        label = eth ? "Ethernet" : (wifi ? name : (wifiOff ? "Wi-Fi off" : "Offline"));
    }

    Process {
        id: proc

        // The access-point list is only asked for while wifi is connected
        command: ["sh", "-c", "d=$(nmcli -t -f TYPE,STATE device); echo \"$d\"; echo ---; case \"$d\" in *wifi:connected*) nmcli -t -f IN-USE,SIGNAL,SSID device wifi list --rescan no 2>/dev/null;; esac"]

        stdout: StdioCollector {
            onStreamFinished: root.parse(text)
        }
    }

    Timer {
        interval: 5000
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: root.refresh()
    }
}
