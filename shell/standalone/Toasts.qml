// Notification toasts: a stack of cards in the top right corner, under the bar, on the
// screen that has focus. Each one is a ToastCard: it runs down its own clock (the ruler
// along its foot, held while the pointer is over it); critical ones stay until dismissed. Click a card to dismiss it, or press
// its default action when the app gave one. They are never shown while do not disturb
// is on or the centre is open: the server keeps `active` empty then.
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import qs.core
import qs.components
import qs.services

Variants {
    model: Quickshell.screens

    delegate: PanelWindow {
        id: win

        required property var modelData

        readonly property bool onThisScreen: SurfaceState.focusedScreen === "" ? modelData === Quickshell.screens[0] : SurfaceState.focusedScreen === modelData.name

        screen: modelData
        visible: onThisScreen && NotificationServer.active.length > 0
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

        Column {
            id: stack

            x: Tokens.spaceXl
            y: Tokens.spaceXl
            width: 360
            spacing: Tokens.spaceMd

            Repeater {
                // Matched by key, so a card that is already up keeps its clock when
                // another arrives or goes (a plain array would rebuild them all).
                // Only the screen showing them has cards: a hidden screen's clocks
                // would run on, and expire a toast the pointer is holding.
                model: ScriptModel {
                    values: win.onThisScreen ? NotificationServer.active : []
                    objectProp: "key"
                }

                delegate: ToastCard {
                    id: toast

                    required property var modelData
                    readonly property var e: modelData

                    width: stack.width
                    icon: NotificationText.iconSource(e)
                    letter: NotificationText.initial(e.appName)
                    app: e.appName
                    summary: e.summary
                    body: e.body
                    critical: e.critical
                    ms: NotificationServer.toastMs(e)
                    stamp: e.time
                    onExpired: NotificationServer.dismissEntry(e)
                    onClicked: {
                        if (e.actions.some(a => a.id === "default"))
                            NotificationServer.invokeAction(e, "default");
                        else
                            NotificationServer.dismissEntry(e);
                    }
                }
            }
        }
    }
}
