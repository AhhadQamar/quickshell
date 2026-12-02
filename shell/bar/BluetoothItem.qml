// Bluetooth: click opens the manager, right click switches the adapter.
// Hover says what is connected. Absent on a machine without an adapter.
import QtQuick
import qs.core
import qs.components
import qs.services

StatItem {
    id: stat

    present: BluetoothState.present
    label: !BluetoothState.powered ? "Off" : (BluetoothState.connected ? BluetoothState.linked[0].name + (BluetoothState.linked.length > 1 ? "  +" + (BluetoothState.linked.length - 1) : "") : "On")
    iconColor: !BluetoothState.powered ? Tokens.dim : (BluetoothState.connected ? Tokens.accent : Tokens.text)
    labelColor: !BluetoothState.powered ? Tokens.dim : Tokens.text
    glyphKey: BluetoothState.powered + ":" + BluetoothState.connected

    glyph: Component {
        BluetoothGlyph {
            color: stat.iconColor
            powered: BluetoothState.powered
            linked: BluetoothState.connected
        }
    }

    onClicked: SurfaceState.toggleAt("bluetooth", stat.centerX())
    onRightClicked: BluetoothState.toggle()
}
