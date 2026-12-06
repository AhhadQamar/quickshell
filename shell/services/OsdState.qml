// What the on-screen display (standalone/Osd.qml) shows, and when. It watches the
// things that change without the shell being asked (volume and mute, brightness, the
// microphone's mute switch, Caps and Num Lock, do not disturb) and calls `show(kind)`.
// Volume and brightness are LEVELS (a meter at the value); the rest are SWITCHES (the
// same meter, full when on and empty when off). Nothing here draws anything.
//
// Quiet on purpose: nothing is announced for the first moments after start, nor for a
// level or mute change that only follows a new default output or microphone (a headset
// connecting is not something you pressed), nor for do not disturb while the
// notification centre is open (it shows the state itself), nor for volume or brightness
// while the volume tab is open (the tab shows them live).
//
// Test it with:  wpctl set-volume @DEFAULT_AUDIO_SINK@ 5%+
//                brightnessctl set 5%+
//                wpctl set-mute @DEFAULT_AUDIO_SOURCE@ toggle
// or fake one:   QS_DEV=1 qs -p shell, then  qs -p shell ipc call dev osd caps

pragma Singleton
import QtQuick
import Quickshell

Singleton {
    id: root

    // How long it stays up; a switch stays longer, since nothing is held down to keep it
    readonly property int levelMs: 1500
    readonly property int switchMs: 2200
    // After a new default device, changes this soon are the device's, not yours
    readonly property int deviceSettleMs: 900

    // "volume", "brightness", "mic", "caps", "num" or "dnd"
    property string kind: "volume"
    property bool shown: false
    // Stays false while the shell starts and the first values arrive
    property bool ready: false

    // Every time something is announced. `fresh` is true when the kind changed, so the
    // window can jump to the new value instead of sliding there from the old kind's.
    signal presented(bool fresh)

    property double sinkAt: Date.now()
    property double sourceAt: Date.now()

    readonly property bool isVolume: kind === "volume"
    readonly property bool isLevel: kind === "volume" || kind === "brightness"
    readonly property bool switchOn: kind === "mic" ? !Audio.micMuted : kind === "caps" ? LockKeys.capsOn : kind === "num" ? LockKeys.numOn : kind === "dnd" ? NotificationServer.doNotDisturb : true
    // Grey: sound that is muted, or a switch that is off (the microphone: muted)
    readonly property bool dimmed: isLevel ? (isVolume && Audio.muted) : !switchOn
    // Whole percent, so a number never shows a fraction. Volume can go past 100.
    readonly property int percent: isLevel ? (isVolume ? Math.round(Audio.volume * 100) : Brightness.percent) : (switchOn ? 100 : 0)
    // Past 100% the meter has run out; the colour says so
    readonly property bool over: isVolume && !Audio.muted && percent > 100
    // How much of the meter is lit, 0..1
    readonly property real value: isLevel ? Math.min(1, percent / 100) : (switchOn ? 1 : 0)

    readonly property string title: ({
            "volume": "Volume",
            "brightness": "Brightness",
            "mic": "Microphone",
            "caps": "Caps Lock",
            "num": "Num Lock",
            "dnd": "Do not disturb"
        })[kind] ?? ""

    readonly property string detail: {
        if (kind === "volume")
            return Audio.parts(Audio.sink).title;
        if (kind === "brightness")
            return "Display";
        if (kind === "mic")
            return Audio.parts(Audio.source).title;
        if (kind === "dnd" && NotificationServer.doNotDisturb && NotificationServer.dndUntil > 0)
            return "until " + Qt.formatTime(new Date(NotificationServer.dndUntil), Config.clock12h ? "h:mm AP" : "HH:mm");
        return "";
    }

    // What the right-hand end says: the number for a level, a word for the rest
    readonly property string reading: {
        if (kind === "mic")
            return switchOn ? "Live" : "Muted";
        if (isLevel)
            return dimmed ? "Muted" : percent + "%";
        return switchOn ? "On" : "Off";
    }

    // The lock keys have no picture: a letter in the chip (A for Caps Lock, a when off)
    readonly property string letter: kind === "caps" ? (LockKeys.capsOn ? "A" : "a") : kind === "num" ? "1" : ""

    function show(which: string): void {
        if (!ready)
            return;
        if (SurfaceState.current === "volume" && (which === "volume" || which === "brightness"))
            return;
        const fresh = which !== kind;
        kind = which;
        shown = true;
        // restart pushes the hide back while you keep adjusting
        hide.restart();
        presented(fresh);
    }

    function fromSink(): void {
        if (Date.now() - sinkAt > deviceSettleMs)
            show("volume");
    }

    Timer {
        id: hide

        interval: root.isLevel ? root.levelMs : root.switchMs
        onTriggered: root.shown = false
    }

    Timer {
        running: true
        interval: 1500
        onTriggered: root.ready = true
    }

    // These run whoever changed the value: a key bind, the bar's scroll wheel, an app
    Connections {
        target: Audio

        function onSinkChanged() {
            root.sinkAt = Date.now();
        }
        function onVolumeChanged() {
            root.fromSink();
        }
        function onMutedChanged() {
            root.fromSink();
        }
        function onSourceChanged() {
            root.sourceAt = Date.now();
        }
        function onMicMutedChanged() {
            if (Date.now() - root.sourceAt > root.deviceSettleMs)
                root.show("mic");
        }
    }

    Connections {
        target: Brightness

        function onPercentChanged() {
            root.show("brightness");
        }
    }

    Connections {
        target: LockKeys

        function onToggled(which) {
            root.show(which);
        }
    }

    Connections {
        target: NotificationServer

        function onDoNotDisturbChanged() {
            // The centre is open on the same edge and shows it already
            if (!NotificationServer.centerOpen)
                root.show("dnd");
        }
    }
}
