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

    // Pipewire objects only report volume and mute while something tracks them.
    PwObjectTracker {
        objects: [root.sink]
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

    function pick(node): void {
        Pipewire.preferredDefaultAudioSink = node;
    }
}
