// The toasts that are up: the newest few as cards, and "+N more" for the rest. host/
// ToastDrop hangs them from the bar; standalone/Toasts floats them while a panel is open.
import QtQuick
import Quickshell
import qs.core
import qs.components
import qs.services

Column {
    id: stack

    // Cards are only built while this home is the one showing them: a hidden copy
    // would run its clocks on, and expire a toast the pointer is holding
    property bool live: false
    // Drawn inside the bar's outline: no box of their own
    property bool flat: false
    // Only so many cards fit. Newest first; critical ones never time out, so
    // they leave one slot free for the others while there are any.
    readonly property int maxCards: 3
    readonly property var cards: {
        const all = NotificationServer.active;
        const urgent = all.filter(n => n.critical);
        const normal = all.filter(n => !n.critical);
        const u = urgent.slice(0, Math.max(maxCards - 1, maxCards - normal.length));
        const rest = normal.slice(0, maxCards - u.length);
        return all.filter(n => u.includes(n) || rest.includes(n));
    }
    readonly property int waiting: NotificationServer.active.length - cards.length

    spacing: Tokens.spaceMd

    Repeater {
        // Matched by key, so a card that is already up keeps its clock when
        // another arrives or goes (a plain array would rebuild them all).
        // Only the screen showing them has cards: a hidden screen's clocks
        // would run on, and expire a toast the pointer is holding.
        model: ScriptModel {
            values: stack.live ? stack.cards : []
            objectProp: "key"
        }

        delegate: ToastCard {
            id: toast

            required property var modelData
            required property int index
            readonly property var e: modelData

            width: stack.width
            flat: stack.flat
            divided: stack.flat && index > 0
            icon: NotificationText.iconSource(e)
            letter: NotificationText.initial(e.appName)
            app: e.appName
            summary: e.summary
            body: e.body
            critical: e.critical
            ms: NotificationServer.toastMs(e)
            stamp: e.time
            initial: ToastClocks.left(e)
            onRemainChanged: ToastClocks.keep(e, remain)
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
            // Puts the pop-up away; it stays in the notification panel
            onClosed: NotificationServer.dismissEntry(e)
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
        visible: stack.waiting > 0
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
            text: "+" + stack.waiting + " more"
            color: Tokens.dim
            font.pixelSize: Tokens.fsMeta
        }

        TapHandler {
            onTapped: SurfaceState.open("notifications")
        }
    }
}
