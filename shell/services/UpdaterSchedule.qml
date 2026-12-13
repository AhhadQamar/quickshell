pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.UPower

// The updater's own clock: a first check a little after login (so it doesn't compete with startup),
// then one every few hours. A scheduled check stays quiet on a low battery and on a metered
// connection (a check can download changed inputs); a check you start yourself always runs.
// Never put curly braces above "pragma Singleton".

Singleton {
    id: root

    property bool answered: false

    function start(): void {
        first.running = true;
        every.running = true;
    }

    function run(): void {
        if (Updater.busy)
            return;
        answered = false;
        metered.running = true;
    }

    function go(isMetered: bool): void {
        if (Updater.busy)
            return;
        const bat = UPower.displayDevice;
        const onBattery = bat && bat.isPresent && bat.state === UPowerDeviceState.Discharging;
        const raw = bat ? bat.percentage : 1;
        const pct = Math.round(raw > 1 ? raw : raw * 100);
        if (onBattery && pct < Config.minBatteryForCheck)
            Updater.skipped = "battery at " + pct + "%";
        else if (isMetered)
            Updater.skipped = "metered connection";
        else
            Updater.check(true);
    }

    Timer {
        id: first

        interval: 90000
        onTriggered: root.run()
    }

    Timer {
        id: every

        interval: Config.updateCheckHours * 3600000
        repeat: true
        onTriggered: root.run()
    }

    // NetworkManager's own verdict: 1 = metered, 3 = probably metered
    Process {
        id: metered

        command: ["busctl", "get-property", "org.freedesktop.NetworkManager", "/org/freedesktop/NetworkManager", "org.freedesktop.NetworkManager", "Metered"]
        stdout: StdioCollector {
            onStreamFinished: {
                root.answered = true;
                const m = text.match(/u\s+(\d)/);
                root.go(m !== null && (m[1] === "1" || m[1] === "3"));
            }
        }
        // No busctl or no NetworkManager: treat the connection as unmetered
        onExited: if (!root.answered) {
            root.answered = true;
            root.go(false);
        }
    }
}
