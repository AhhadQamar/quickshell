// Battery: the fill glides by itself; only plugging in swells the picture.
import QtQuick
import qs.core
import qs.components
import qs.services

StatItem {
    id: item

    readonly property color tone: Power.charging ? Tokens.ok : (Power.percent <= 15 ? Tokens.critical : Tokens.text)

    present: Power.present
    label: Power.percent + "%"
    iconColor: tone
    labelColor: tone
    alwaysShowLabel: true
    glyphKey: Power.charging

    glyph: Component {
        BatteryGlyph {
            color: item.iconColor ?? Tokens.text
            level: Power.level
            charging: Power.charging
        }
    }
}
