pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Services.Pipewire

// The default audio output: volume, mute, and the outputs to pick from.

Singleton {
    id: root

    readonly property var sink: Pipewire.defaultAudioSink
    readonly property real volume: sink?.audio?.volume ?? 0
    readonly property bool muted: sink?.audio?.muted ?? false
    // Every audio output; the one in use is Pipewire.defaultAudioSink
    readonly property var outputs: Pipewire.nodes.values.filter(n => n.isSink && !n.isStream)

    // The default microphone: only its mute switch is used (the OSD announces it)
    readonly property var source: Pipewire.defaultAudioSource
    readonly property bool micMuted: source?.audio?.muted ?? false
    readonly property real micVolume: source?.audio?.volume ?? 0
    readonly property var inputs: Pipewire.nodes.values.filter(n => !n.isSink && !n.isStream && n.audio)

    // Pipewire objects only report volume and mute while something tracks them.
    PwObjectTracker {
        objects: [root.sink]
    }

    PwObjectTracker {
        objects: [root.source]
    }

    // Applications playing sound, one stream each. Every node is tracked, because
    // a node only reports its properties and volume once it has been bound ("ready").
    readonly property var streams: Pipewire.nodes.values.filter(n => n.ready && n.isStream && n.audio && (n.properties?.["media.class"] ?? "") === "Stream/Output/Audio")

    PwObjectTracker {
        objects: Pipewire.nodes.values
    }

    function toggleMic(): void {
        if (source?.audio)
            source.audio.muted = !source.audio.muted;
    }

    function setMic(value: real): void {
        if (source?.audio)
            source.audio.volume = Math.max(0, Math.min(1, value));
    }

    // The next microphone in the list becomes the default
    function nextInput(): void {
        if (inputs.length > 1)
            Pipewire.preferredDefaultAudioSource = inputs[(inputs.indexOf(source) + 1) % inputs.length];
    }

    function toggleMute(): void {
        if (sink?.audio)
            sink.audio.muted = !sink.audio.muted;
    }

    function nudge(delta: real): void {
        if (!sink?.audio)
            return;
        const step = delta > 0 ? 0.05 : -0.05;
        sink.audio.volume = Math.max(0, Math.min(1, sink.audio.volume + step));
    }

    function set(value: real): void {
        if (sink?.audio)
            sink.audio.volume = Math.max(0, Math.min(1, value));
    }

    // "Family 17h/19h HD Audio Controller Analog Stereo" -> the device and its port
    function parts(node) {
        const full = node ? (node.description || node.nickname || node.name || "") : "";
        const m = full.match(/^(.*?)\s+(Analog Stereo|Analog Surround [\d.]+|Digital Stereo.*|Stereo|Speakers?|Headphones|Headset|Line Out|HDMI.*|DisplayPort.*|Mono)$/i);
        return m && m[1] ? {
            "title": m[1],
            "detail": m[2]
        } : {
            "title": full,
            "detail": ""
        };
    }

    function kindOf(node): string {
        const s = ((node?.description ?? "") + " " + (node?.name ?? "")).toLowerCase();
        if (/headphone|headset|bluez|bluetooth|airpods/.test(s))
            return "headphones";
        if (/hdmi|displayport|\bdp\b|monitor/.test(s))
            return "display";
        return "speaker";
    }

    function appName(node): string {
        const p = node?.properties;
        return p?.["application.name"] || p?.["node.name"] || node?.name || "";
    }

    // Several streams from one app (browser tabs) go by what they are playing
    function streamName(node): string {
        const name = appName(node);
        const twins = streams.filter(n => appName(n) === name).length > 1;
        return (twins && node?.properties?.["media.name"]) || name;
    }

    function toggleStream(node): void {
        if (node?.audio)
            node.audio.muted = !node.audio.muted;
    }

    function setStream(node, value: real): void {
        if (node?.audio)
            node.audio.volume = Math.max(0, Math.min(1, value));
    }

    function pickInput(node): void {
        Pipewire.preferredDefaultAudioSource = node;
    }

    function pick(node): void {
        Pipewire.preferredDefaultAudioSink = node;
    }
}
