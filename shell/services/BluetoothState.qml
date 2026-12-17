pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Bluetooth

// The Bluetooth adapter, the devices it knows and what the person is doing with
// them. There is no Bluetooth item in the bar on a machine without an adapter.
//
// It talks to BlueZ through Quickshell's own Bluetooth module, so there is no
// polling and no helper process: every state here is live. While a surface shows
// the list (`watching`) the adapter scans, so what is nearby shows up by itself.
//
// Pairing needs the device to agree without a code (headphones, speakers, mice and
// most phones do). A device that asks for a PIN needs a BlueZ agent running, which
// this is not; `error` says so when pairing does not finish.

Singleton {
    id: root

    readonly property var adapter: Bluetooth.defaultAdapter
    readonly property bool present: adapter !== null
    readonly property bool powered: adapter?.enabled ?? false
    readonly property bool scanning: adapter?.discovering ?? false
    // Every device that is connected now
    readonly property var linked: (adapter?.devices?.values ?? []).filter(d => d.connected)
    readonly property bool connected: linked.length > 0

    // A surface that shows the list sets this while it is open
    property bool watching: false

    // Connected first, then paired, then nearby; by name inside each group. A device
    // with no name is only an address, and a nearby one shows only while scanning
    // or while it is being paired.
    readonly property var list: {
        const all = adapter?.devices?.values ?? [];
        const rank = d => d.connected ? 0 : (d.paired ? 1 : 2);
        return all.filter(d => (d.name ?? "") !== "" && (d.paired || d.connected || scanning || d === wantDevice)).sort((a, b) => rank(a) - rank(b) || a.name.localeCompare(b.name));
    }
    // `list` is a new array on every change. This says whether anything that matters
    // changed, so `shown` (what a ListView is given) is replaced only then, and the
    // rows are not rebuilt for nothing.
    readonly property string listSig: list.map(d => d.address + ":" + (d.connected ? 2 : d.paired ? 1 : 0) + ":" + d.name).join("|")
    property var shown: []

    // The first connected device that says how full its battery is
    readonly property var batDev: linked.find(d => d.batteryAvailable) ?? null
    readonly property real batLevel: batDev ? levelOf(batDev) : 0

    // The device being connected or paired, and which of the two
    property var wantDevice: null
    property string wantAddr: ""
    property string wantKind: ""
    // The last failure, and the device it belongs to
    property string error: ""
    property string errorFor: ""

    readonly property string status: {
        if (!powered)
            return "Off";
        if (wantAddr !== "")
            return wantKind === "pair" ? "Pairing…" : "Connecting…";
        const n = linked.length;
        return n > 0 ? n + " connected" : "Not connected";
    }

    function levelOf(d): real {
        const b = d.battery ?? 0;
        return Math.max(0, Math.min(1, b > 1 ? b / 100 : b));
    }

    // "headphones", "speaker" or "other", from the kind BlueZ reports
    function kindOf(icon): string {
        const i = icon ?? "";
        if (i.indexOf("headset") >= 0 || i.indexOf("headphone") >= 0)
            return "headphones";
        return i.indexOf("audio") >= 0 ? "speaker" : "other";
    }

    // BlueZ may be mid-connect for a reason other than our click
    function busyOf(d): bool {
        return d.address === wantAddr || d.state === BluetoothDeviceState.Connecting || d.state === BluetoothDeviceState.Disconnecting;
    }

    // The few words on the right of a device's row
    function detailOf(d): string {
        if (d.address === wantAddr)
            return wantKind === "pair" ? "Pairing…" : "Connecting…";
        if (d.state === BluetoothDeviceState.Connecting)
            return "Connecting…";
        if (d.state === BluetoothDeviceState.Disconnecting)
            return "Disconnecting…";
        if (d.connected)
            return d.batteryAvailable ? Math.round(levelOf(d) * 100) + "%" : "";
        return d.paired ? "Paired" : "Pair";
    }

    function clearWant(): void {
        wantTimer.stop();
        wantDevice = null;
        wantAddr = "";
        wantKind = "";
        // Closed while it was working: now it can stop looking
        if (!watching && adapter && adapter.discovering)
            adapter.discovering = false;
    }

    // One click on a row: drop a connected device, join a paired one, pair a new
    // one. A click on the device already being worked on gives up on it.
    function act(d): void {
        error = "";
        errorFor = "";
        if (wantAddr !== "") {
            if (wantAddr === d.address) {
                if (wantKind === "pair")
                    d.cancelPair();
                clearWant();
            }
            return;
        }
        if (d.connected) {
            d.connected = false;
            return;
        }
        wantDevice = d;
        wantAddr = d.address;
        if (d.paired) {
            wantKind = "connect";
            d.connected = true;
        } else {
            wantKind = "pair";
            d.pair();
        }
        // Neither BlueZ call says when it has failed, so give it a while
        wantTimer.interval = wantKind === "pair" ? 25000 : 12000;
        wantTimer.restart();
    }

    function dropAll(): void {
        for (const d of linked)
            d.connected = false;
    }

    function forget(d): void {
        d.forget();
    }

    function toggle(): void {
        if (adapter)
            adapter.enabled = !adapter.enabled;
    }

    function toggleScan(): void {
        if (adapter)
            adapter.discovering = !adapter.discovering;
    }

    // A failure is old news once that device has connected after all
    onLinkedChanged: if (linked.some(d => d.address === errorFor)) {
        error = "";
        errorFor = "";
    }

    onListSigChanged: shown = list
    Component.onCompleted: shown = list

    onWatchingChanged: {
        if (watching) {
            error = "";
            errorFor = "";
            if (powered)
                adapter.discovering = true;
        } else if (adapter && adapter.discovering && wantAddr === "") {
            adapter.discovering = false;
        }
    }

    // Switched on while a surface is open: start looking
    Connections {
        target: root.adapter
        ignoreUnknownSignals: true

        function onEnabledChanged(): void {
            // Switched off: give up on a connect or pair instead of timing out later
            if (!root.adapter.enabled) {
                root.clearWant();
                root.error = "";
            }
            if (root.watching && root.adapter.enabled)
                root.adapter.discovering = true;
        }
    }

    // Follow the device being worked on, even if it drops off the list: a pairing
    // that completes goes on to trust and connect it, and a device that ends up
    // connected is done with.
    Connections {
        target: root.wantDevice
        ignoreUnknownSignals: true

        function onPairedChanged(): void {
            const d = root.wantDevice;
            if (d && d.paired && root.wantKind === "pair") {
                d.trusted = true;
                root.wantKind = "connect";
                d.connected = true;
                wantTimer.interval = 12000;
                wantTimer.restart();
            }
        }
        function onConnectedChanged(): void {
            if (root.wantDevice && root.wantDevice.connected)
                root.clearWant();
        }
    }

    // Time ran out on a connect or a pair
    Timer {
        id: wantTimer

        onTriggered: {
            const d = root.wantDevice;
            const name = d ? d.name : "the device";
            if (root.wantKind === "pair") {
                if (d)
                    d.cancelPair();
                root.error = "Could not pair with " + name + ". It may need a PIN, which needs a Bluetooth agent.";
            } else {
                root.error = "Could not connect to " + name + ".";
            }
            root.errorFor = root.wantAddr;
            root.clearWant();
        }
    }
}
