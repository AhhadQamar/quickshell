// Notification toasts: a stack of cards in the top right corner, under the bar, on the
// screen that has focus. Each one is a ToastCard: it runs down its own clock (the ruler
// along its foot, held while the pointer is over it); critical ones stay until dismissed. Click a card to dismiss it (or run
// its default action when the app gave one); its buttons are the ones the centre has. They are never shown while do not disturb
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

        // Only so many cards fit. Newest first; critical ones never time out, so
        // they leave one slot free for the others while there are any.
        readonly property int maxCards: 4
        readonly property var cards: {
            const all = NotificationServer.active;
            const urgent = all.filter(n => n.critical);
            const normal = all.filter(n => !n.critical);
            const u = urgent.slice(0, Math.max(maxCards - 1, maxCards - normal.length));
            const rest = normal.slice(0, maxCards - u.length);
            return all.filter(n => u.includes(n) || rest.includes(n));
        }
        readonly property int waiting: NotificationServer.active.length - cards.length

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
                    values: win.onThisScreen ? win.cards : []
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
                    actions: e.ref ? e.actions : []
                    code: NotificationText.codeOf(e)
                    link: NotificationText.linkOf(e)
                    onInvoked: id => NotificationServer.invokeAction(e, id)
                    onCopyCode: {
                        Quickshell.execDetached(["wl-copy", code]);
                        NotificationServer.dismissEntry(e);
                    }
                    onOpenLink: {
                        Quickshell.execDetached(["xdg-open", link]);
                        NotificationServer.dismissEntry(e);
                    }
                    onExpired: NotificationServer.dismissEntry(e)
                    onClicked: {
                        if (e.actions.some(a => a.id === "default"))
                            NotificationServer.invokeAction(e, "default");
                        else
                            NotificationServer.dismissEntry(e);
                    }
                }
            }

            // The rest wait their turn; a click shows them all in the centre
            Rectangle {
                visible: win.waiting > 0
                anchors.right: parent.right
                width: more.implicitWidth + 2 * Tokens.spaceLg
                height: Tokens.buttonCompact
                radius: height / 2
                color: Tokens.surface
                border.width: 1
                border.color: Tokens.outline

                Label {
                    id: more

                    anchors.centerIn: parent
                    text: "+" + win.waiting + " more"
                    color: Tokens.dim
                    font.pixelSize: Tokens.fsMeta
                }

                TapHandler {
                    onTapped: SurfaceState.open("notifications")
                }
            }
        }
    }
}
