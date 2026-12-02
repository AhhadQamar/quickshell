// CPU, memory and temperature: the ring is the CPU load, hover for the numbers,
// red when it runs hot.
import QtQuick
import qs.core
import qs.components
import qs.services

StatItem {
    id: stat

    readonly property bool hot: Sysinfo.cpuPercent >= 90 || Sysinfo.temp >= 85

    label: "CPU " + Sysinfo.cpuPercent + "%  ·  RAM " + Sysinfo.memUsed.toFixed(1) + "G" + (Sysinfo.temp > 0 ? "  ·  " + Sysinfo.temp + "°C" : "")
    iconColor: hot ? Tokens.critical : Tokens.text
    labelColor: hot ? Tokens.critical : Tokens.text
    ring: Sysinfo.cpuPercent / 100
    ringColor: hot ? Tokens.critical : Tokens.accent
    glyphKey: hot

    glyph: Component {
        CpuGlyph {
            color: stat.iconColor
        }
    }
}
