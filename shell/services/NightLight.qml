pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import qs.core

// The brain of the night light: no UI in here. It keeps `hyprsunset` running (started with
// --identity, that is "no filter") and tells it the temperature with `hyprctl hyprsunset`. It
// cannot read the filter's state back, so it keeps track itself, and keeps it in a file so a
// restart of the shell picks up where it was. It lives outside the panel so the filter survives the panel closing, and so the
// hypridle `nightlight reapply` call works with the panel closed.
// The panel is surfaces/nightlight; its IPC door is host/NightLightIpc.

Singleton {
    id: root

    readonly property int minTemp: 2000
    readonly property int maxTemp: 6500
    readonly property int step: 100
    // Each preset's colour is the one its temperature gives (core/Kelvin)
    readonly property var presets: [
        {
            "label": "Candle",
            "temp": 2500
        },
        {
            "label": "Warm",
            "temp": 3500
        },
        {
            "label": "Evening",
            "temp": 4500
        },
        {
            "label": "Soft",
            "temp": 5500
        }
    ]

    property bool filterOn: false
    property int temperature: 3500
    property int crashCount: 0
    // The colour the screen is taking; the dim colour while the filter is off
    readonly property color tint: filterOn ? Kelvin.at(temperature) : Tokens.dim
    readonly property string name: nameFor(temperature)
    // Which preset the temperature is on, -1 for none
    readonly property int activeIndex: presets.findIndex(p => p.temp === temperature)

    // Back from the file once the daemon is up, as it was left
    property bool loaded: false
    property bool daemonUp: false
    property bool restored: false

    function tryRestore(): void {
        if (loaded && daemonUp && !restored) {
            restored = true;
            // The daemon needs a moment before it takes commands
            settle.start();
        }
    }

    onTemperatureChanged: if (loaded)
        saveTimer.restart()
    onFilterOnChanged: if (loaded)
        saveTimer.restart()

    // Touch this at startup: it starts the daemon
    function start(): void {
        if (!daemon.running && crashCount === 0)
            daemon.running = true;
    }

    // Round to the nearest step and keep inside the scale
    function snap(v: real): int {
        return Math.max(minTemp, Math.min(maxTemp, Math.round(v / step) * step));
    }

    function nameFor(t: int): string {
        const i = presets.findIndex(p => p.temp === t);
        return i >= 0 ? presets[i].label : "Custom";
    }

    // Send the state to hyprsunset
    function apply(): void {
        if (filterOn)
            Quickshell.execDetached(["hyprctl", "hyprsunset", "temperature", String(temperature)]);
        else
            Quickshell.execDetached(["hyprctl", "hyprsunset", "identity"]);
    }

    // Any adjustment also switches the filter on
    function setTemperature(t: real): void {
        temperature = snap(t);
        filterOn = true;
        apply();
    }

    // While the ruler is dragged: about ten updates a second, the first one at once
    function slide(t: real): void {
        temperature = snap(t);
        filterOn = true;
        if (throttle.running)
            pending = true;
        else {
            apply();
            throttle.start();
        }
    }

    function slideEnd(): void {
        throttle.stop();
        pending = false;
        apply();
    }

    function togglePower(): void {
        filterOn = !filterOn;
        apply();
    }

    // The next warmer (-1) or cooler (1) preset than where the temperature is now
    function stepPreset(dir: int): void {
        const list = dir > 0 ? presets.filter(p => p.temp > temperature) : presets.filter(p => p.temp < temperature).reverse();
        if (list.length > 0)
            setTemperature(list[0].temp);
    }

    // Some drivers drop the colour matrix when a display is powered off and on
    // (hypridle calls this through IPC after waking the screen).
    function reapply(): void {
        if (filterOn)
            apply();
    }

    property bool pending: false

    Component.onCompleted: Quickshell.execDetached(["mkdir", "-p", Config.stateDir])

    FileView {
        id: stateFile

        path: Config.stateDir + "/nightlight.json"
        printErrors: false
        onLoaded: {
            try {
                const d = JSON.parse(text());
                root.temperature = root.snap(Number(d.temperature) || root.temperature);
                // Only on if it was on, and the file is not left over from long ago
                root.filterOn = d.on === true;
            } catch (e) {}
            root.loaded = true;
            root.tryRestore();
        }
        // First run: nothing saved yet
        onLoadFailed: {
            root.loaded = true;
        }
    }

    Timer {
        id: saveTimer

        interval: 1000
        onTriggered: stateFile.setText(JSON.stringify({
            "on": root.filterOn,
            "temperature": root.temperature
        }))
    }

    Timer {
        id: settle

        interval: 800
        onTriggered: root.reapply()
    }

    Timer {
        id: throttle

        interval: 100
        onTriggered: {
            if (root.pending) {
                root.pending = false;
                root.apply();
                throttle.start();
            }
        }
    }

    // `pkill` first so a stray old instance cannot hold the socket. It inherits Quickshell's
    // environment, so it sees HYPRLAND_INSTANCE_SIGNATURE, which `hyprctl hyprsunset` needs.
    Process {
        id: daemon

        command: ["sh", "-c", "pkill -x hyprsunset; exec hyprsunset --identity"]
        onRunningChanged: {
            root.daemonUp = running;
            if (running) {
                stable.restart();
                root.tryRestore();
            }
        }
        onExited: (exitCode, exitStatus) => {
            stable.stop();
            root.filterOn = false;
            root.crashCount += 1;
            if (root.crashCount <= 5)
                restart.start();
            else
                console.warn("NightLight: hyprsunset keeps exiting (code " + exitCode + "), giving up. Run `hyprsunset --identity` in a terminal to see why.");
        }
    }

    Timer {
        id: restart

        interval: 2000
        onTriggered: daemon.running = true
    }

    // If the daemon survives this long, forgive past crashes: five failures spread across weeks
    // should not count like five in a row.
    Timer {
        id: stable

        interval: 30000
        onTriggered: root.crashCount = 0
    }
}
