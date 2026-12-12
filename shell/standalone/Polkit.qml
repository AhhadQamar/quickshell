// Where the polkit prompt is shown: one window over the whole screen that has focus, a soft scrim
// and the card in the middle. It is modal on purpose, so a stray click can't cancel it: the window
// takes the keyboard and a click on the scrim does nothing. The state is services/PolkitState and
// the look is components/PolkitCard. Not an IPC target: polkit starts it (test:  pkexec true).
import QtQuick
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
        // Stays up while the card fades out
        readonly property bool shown: PolkitState.isOpen && onThisScreen

        screen: modelData
        visible: shown || veil.opacity > 0.01
        color: "transparent"
        exclusionMode: ExclusionMode.Ignore
        WlrLayershell.namespace: "qs-polkit"
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.keyboardFocus: shown ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

        anchors {
            top: true
            bottom: true
            left: true
            right: true
        }

        onShownChanged: if (shown)
            card.focusField()

        Rectangle {
            id: veil

            anchors.fill: parent
            color: Qt.alpha(Matugen.background, 0.55)
            opacity: win.shown ? 1 : 0

            Behavior on opacity {
                NumberAnimation {
                    duration: Tokens.baseMs
                }
            }

            // A click on the dimmed screen does nothing
            MouseArea {
                anchors.fill: parent
                onPressed: card.focusField()
            }
        }

        PolkitCard {
            id: card

            anchors.horizontalCenter: parent.horizontalCenter
            y: Math.round(parent.height * 0.32) + (win.shown ? 0 : 10)
            opacity: win.shown ? 1 : 0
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

            Behavior on opacity {
                NumberAnimation {
                    duration: Tokens.baseMs
                }
            }
            Behavior on y {
                NumberAnimation {
                    duration: Tokens.moveMs
                    easing.type: Tokens.easeMove
                }
            }
        }
    }
}
