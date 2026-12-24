// Battery: the fill glides by itself; only plugging in swells the picture.
// A click (left or middle) opens quick settings.
import QtQuick
import qs.core
import qs.components
import qs.services

StatItem {
    id: stat

    readonly property color tone: Power.charging ? Tokens.ok : (Power.percent <= 15 ? Tokens.critical : Tokens.text)

    present: Power.present
    onClicked: SurfaceState.toggleAt("quick", stat.centerX())
    onMiddleClicked: SurfaceState.toggleAt("quick", stat.centerX())
    label: Power.percent + "%"
    iconColor: tone
    labelColor: tone
    alwaysShowLabel: true
    glyphKey: Power.charging

    glyph: Component {
        BatteryGlyph {
            color: stat.iconColor
            level: Power.level
            charging: Power.charging
        }
    }
}
