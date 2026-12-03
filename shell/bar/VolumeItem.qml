// Volume: click mutes, scroll changes it, right click opens the volume tab.
// The ring is the volume, the same one the OSD shows.
import QtQuick
import qs.core
import qs.components
import qs.services

StatItem {
    id: stat

    label: Audio.muted ? "Muted" : Math.round(Audio.volume * 100) + "%"
    iconColor: Audio.muted ? Tokens.dim : Tokens.text
    labelColor: Audio.muted ? Tokens.dim : Tokens.text
    ring: Audio.muted ? 0 : Audio.volume
    ringColor: Audio.muted ? Tokens.dim : (Audio.volume > 1 ? Tokens.critical : Tokens.accent)
    glyphKey: Audio.muted

    glyph: Component {
        VolumeGlyph {
            color: stat.iconColor
            level: Audio.volume
            muted: Audio.muted
        }
    }

    onClicked: SurfaceState.toggleAt("volume", stat.centerX())
    onRightClicked: Audio.toggleMute()
    onScrolled: delta => Audio.nudge(delta)
}
