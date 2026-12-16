// Notification toasts while a panel is open (otherwise host/ToastDrop hangs them from
// the bar): a stack of cards in the top right corner, on the screen that has focus. Each one is a ToastCard: it runs down its own clock (the ruler
// along its foot, held while the pointer is over it); critical ones stay until dismissed. Click a card to dismiss it (or run
// its default action when the app gave one); its buttons are the ones the centre has. They are never shown while do not disturb
// is on or the centre is open: the server keeps `active` empty then.
import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.core
import qs.components
import qs.services
import qs.host

Variants {
    model: Quickshell.screens

    delegate: PanelWindow {
        id: win

        required property var modelData

        readonly property bool onThisScreen: SurfaceState.focusedScreen === "" ? modelData === Quickshell.screens[0] : SurfaceState.focusedScreen === modelData.name

        // With a panel open the bar's outline is taken: float instead (see host/ToastDrop)
        readonly property bool covered: onThisScreen && SurfaceState.current !== "" && (SurfaceState.screenName === "" || SurfaceState.screenName === modelData.name)
        screen: modelData
        visible: covered && NotificationServer.active.length > 0
        color: "transparent"
        exclusionMode: ExclusionMode.Ignore
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
        implicitWidth: 360 + 2 * Tokens.spaceXl
        implicitHeight: Math.max(1, stack.implicitHeight + 2 * Tokens.spaceXl)

        anchors {
            top: true
            right: true
        }
        margins {
            top: Tokens.barH + Tokens.barMarginTop + Tokens.spaceMd
            right: Tokens.barMarginSide
        }

        // Clicks pass through everywhere except the cards
        mask: Region {
            item: stack
        }

        ToastStack {
            id: stack

            x: Tokens.spaceXl
            y: Tokens.spaceXl
            width: 360
            live: win.covered
        }
    }
}
