// Update indicator: only shows when there is something to tell. The picture is
// the updater's state, in the order it matters: busy, failed, update waiting, reboot.
import QtQuick
import qs.core
import qs.components
import qs.services

StatItem {
    id: item

    readonly property bool failed: UpdaterStatus.error !== ""
    // Not called "state": every Item already has a property by that name
    readonly property string mode: UpdaterStatus.busy ? "busy" : failed ? "failed" : UpdaterStatus.available ? "available" : "reboot"

    present: UpdaterStatus.busy || UpdaterStatus.available || failed || UpdaterStatus.rebootPending
    label: UpdaterStatus.summary
    iconColor: failed ? Tokens.critical : (UpdaterStatus.available || UpdaterStatus.busy ? Tokens.accent : Tokens.text)
    badge: UpdaterStatus.available && !UpdaterStatus.busy
    // While it builds, the ring around the picture fills with the progress
    ring: UpdaterStatus.progress
    // A new state swells the picture while the two pictures cross-fade
    glyphKey: mode

    glyph: Component {
        UpdateGlyph {
            color: item.iconColor
            mode: item.mode
        }
    }

    onClicked: SurfaceState.toggle("updater")
}
