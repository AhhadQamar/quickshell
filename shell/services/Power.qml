pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Services.UPower

// The battery, if there is one.

Singleton {
    readonly property var device: UPower.displayDevice
    readonly property bool present: device?.isPresent ?? false
    // 0..1
    readonly property real level: {
        const p = device?.percentage ?? 0;
        return p > 1 ? p / 100 : p;
    }
    readonly property int percent: Math.round(level * 100)
    readonly property bool charging: device ? device.state === UPowerDeviceState.Charging : false
    // Seconds to empty, or to full while charging; 0 when UPower has no estimate
    readonly property real timeLeft: (charging ? device?.timeToFull : device?.timeToEmpty) ?? 0
}
