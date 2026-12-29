// The loudness of one audio node, live. It is its own file so that LiveRuler can load it:
// Quickshell before 0.3.0 has no such type, and then only the meter is missing.
import Quickshell.Services.Pipewire

PwNodePeakMonitor {}
