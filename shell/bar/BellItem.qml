// Bell: click opens the notification centre, right click toggles Do Not Disturb.
// It swings once when a notification arrives.
import QtQuick
import qs.core
import qs.components
import qs.services

StatItem {
    id: stat

    readonly property bool dnd: NotificationServer.doNotDisturb
    readonly property int unread: NotificationServer.unread

    label: dnd ? "Silent" : (unread > 0 ? unread + " new" : "")
    iconColor: dnd ? Tokens.dim : Tokens.text
    badge: unread > 0 && !dnd
    glyphKey: dnd

    glyph: Component {
        BellGlyph {
            color: stat.iconColor
            unread: stat.unread
            dnd: stat.dnd
        }
    }

    onClicked: SurfaceState.toggle("notifications")
    onRightClicked: NotificationServer.toggleDnd()
}
