// The polkit prompt as a tab hanging from the bar, like the other small panels. services/PolkitState
// opens it when polkit asks and closes it when the request is over; the content is components/PolkitCard.
// It is not "modal" (a click elsewhere must not drop a pending request): Esc and Cancel answer
// polkit, and if something else takes the slot the state brings this back.
import QtQuick
import qs.core
import qs.components
import qs.services
import qs.host

Surface {
    id: root

    title: "Authentication"
    kind: "tab"
    preferredWidth: 420
    preferredHeight: card.implicitHeight
    focusItem: card.field

    onCloseRequested: PolkitState.cancel()

    PolkitCard {
        id: card

        flat: true
        width: parent.width
        head: PolkitState.head
        friendly: PolkitState.friendly
        message: PolkitState.message
        iconPath: PolkitState.iconPath
        prompt: PolkitState.prompt
        status: PolkitState.status
        statusIsError: PolkitState.statusIsError
        identity: PolkitState.identityName
        identityCount: PolkitState.identityCount
        busy: PolkitState.busy
        succeeded: PolkitState.succeeded
        ready: PolkitState.ready
        plain: PolkitState.plain
        promptTick: PolkitState.promptTick
        shakeTick: PolkitState.shakeTick
        onSubmit: text => PolkitState.submit(text)
        onCancel: PolkitState.cancel()
        onSwitchIdentity: PolkitState.cycleIdentity()
    }
}
