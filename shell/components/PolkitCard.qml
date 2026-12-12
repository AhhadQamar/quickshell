// The polkit prompt as one card: what is asking (its icon, a lock if it has none), polkit's own
// words in full, who you would be authenticating as, the password field, and Cancel and
// Authenticate. The ruler along the foot is the state: it scans while polkit checks, goes red on a
// wrong password and green on a right one. It takes plain props and sends signals; the state is
// services/PolkitState and the window is standalone/Polkit.
//   Enter authenticates, Esc cancels. The eye shows what you type; Switch steps to the next
//   administrator when polkit offers several.
import QtQuick
import qs.core

Rectangle {
    id: card

    property string head: "Authentication required"
    property string friendly: ""
    property string message: ""
    property string iconPath: ""
    property string prompt: "Password"
    property string status: ""
    property string identity: ""
    property int identityCount: 0
    property bool statusIsError: false
    property bool busy: false
    property bool succeeded: false
    property bool ready: false
    property bool plain: false
    // Watched: a new prompt empties the field, a refusal shakes the card
    property int promptTick: 0
    property int shakeTick: 0

    signal submit(string text)
    signal cancel
    signal switchIdentity

    readonly property color tone: succeeded ? Tokens.ok : (statusIsError ? Tokens.critical : Tokens.accent)
    property bool showPw: false

    // Inside a surface the host draws the panel; flat leaves out the card's own outline
    property bool flat: false
    readonly property alias field: field

    function focusField(): void {
        field.forceActiveFocus();
    }

    onPromptTickChanged: {
        field.text = "";
        field.forceActiveFocus();
    }
    onShakeTickChanged: shake.restart()

    width: 420
    height: implicitHeight
    implicitHeight: col.implicitHeight + 2 * Tokens.panelPad
    radius: Tokens.rowR + 6
    color: flat ? "transparent" : Tokens.surface
    border.width: flat ? 0 : 1
    border.color: Tokens.outline
    antialiasing: true
    transform: Translate {
        id: nudge
    }

    SequentialAnimation {
        id: shake

        NumberAnimation {
            target: nudge
            property: "x"
            to: -10
            duration: 60
        }
        NumberAnimation {
            target: nudge
            property: "x"
            to: 8
            duration: 80
        }
        NumberAnimation {
            target: nudge
            property: "x"
            to: -4
            duration: 70
        }
        NumberAnimation {
            target: nudge
            property: "x"
            to: 0
            duration: 70
        }
    }

    Column {
        id: col

        x: Tokens.panelPad
        y: Tokens.panelPad
        width: card.width - 2 * Tokens.panelPad
        spacing: Tokens.spaceLg

        Row {
            spacing: Tokens.spaceLg

            Rectangle {
                width: 44
                height: 44
                radius: width / 2
                color: Qt.alpha(card.tone, 0.14)
                border.width: 1
                border.color: Qt.alpha(card.tone, 0.5)

                Behavior on color {
                    ColorAnimation {
                        duration: Tokens.baseMs
                    }
                }
                Behavior on border.color {
                    ColorAnimation {
                        duration: Tokens.baseMs
                    }
                }

                AppIcon {
                    id: appIcon

                    anchors.centerIn: parent
                    size: 26
                    source: card.iconPath
                    visible: ready
                }
                LockGlyph {
                    anchors.centerIn: parent
                    width: 16
                    height: 16
                    visible: !appIcon.ready
                    color: card.tone
                }
            }
            Column {
                anchors.verticalCenter: parent.verticalCenter
                spacing: 2

                Label {
                    text: card.head
                    font.pixelSize: Tokens.fsTitle
                    font.weight: Font.Medium
                }
                Label {
                    visible: card.friendly !== "" && !card.succeeded
                    text: card.friendly
                    color: Tokens.dim
                    font.pixelSize: Tokens.fsMeta
                }
            }
        }

        // Polkit's own words, in full: this is what you are agreeing to
        Label {
            width: parent.width
            visible: card.message !== ""
            text: card.message
            wrapMode: Text.Wrap
            color: Qt.alpha(Tokens.text, 0.85)
        }

        Row {
            spacing: Tokens.spaceMd
            visible: card.identity !== ""

            Label {
                anchors.verticalCenter: parent.verticalCenter
                text: "as " + card.identity
                color: Tokens.dim
                font.pixelSize: Tokens.fsMeta
            }
            TextButton {
                visible: card.identityCount > 1
                compact: true
                text: "Switch"
                onClicked: card.switchIdentity()
            }
        }

        // The password pill
        Rectangle {
            width: parent.width
            height: 40
            radius: height / 2
            color: Tokens.field
            border.width: 1
            border.color: field.activeFocus ? Qt.alpha(card.tone, 0.6) : Tokens.outline

            Label {
                anchors.fill: parent
                anchors.leftMargin: Tokens.spaceXl
                anchors.rightMargin: 44
                verticalAlignment: Text.AlignVCenter
                visible: field.text === ""
                text: card.prompt
                color: Tokens.dim
            }
            TextInput {
                id: field

                anchors.fill: parent
                anchors.leftMargin: Tokens.spaceXl
                anchors.rightMargin: 44
                verticalAlignment: TextInput.AlignVCenter
                clip: true
                focus: true
                enabled: card.ready || card.busy
                color: Tokens.text
                selectionColor: Tokens.highlight
                font.family: Tokens.fontFamily
                font.pixelSize: Tokens.fsBody
                echoMode: card.showPw || card.plain ? TextInput.Normal : TextInput.Password
                passwordCharacter: "•"
                onAccepted: card.submit(text)
                Keys.onEscapePressed: card.cancel()
            }
            TextButton {
                anchors.right: parent.right
                anchors.rightMargin: Tokens.spaceSm
                anchors.verticalCenter: parent.verticalCenter
                visible: !card.plain
                compact: true
                text: card.showPw ? "Hide" : "Show"
                onClicked: {
                    card.showPw = !card.showPw;
                    field.forceActiveFocus();
                }
            }
        }

        Label {
            width: parent.width
            visible: card.status !== ""
            text: card.status
            wrapMode: Text.Wrap
            color: card.statusIsError ? Tokens.critical : Tokens.dim
            font.pixelSize: Tokens.fsMeta
        }

        // The state: scans while polkit checks, red after a refusal, green once it has worked
        Item {
            width: parent.width
            height: 12

            ProgressRule {
                anchors.fill: parent
                value: card.succeeded ? 1 : (card.busy ? 0.5 : 0)
                lit: Qt.alpha(card.tone, 0.85)
                markColor: card.tone
                visible: card.busy || card.succeeded
            }
            Rectangle {
                anchors.verticalCenter: parent.verticalCenter
                width: parent.width
                height: 1
                color: Tokens.outline
                visible: !card.busy && !card.succeeded
            }
        }

        Row {
            anchors.right: parent.right
            spacing: Tokens.spaceMd

            TextButton {
                text: "Cancel"
                onClicked: card.cancel()
            }
            TextButton {
                primary: true
                text: card.busy ? "Checking" : "Authenticate"
                opacity: card.ready && field.text !== "" ? 1 : 0.5
                onClicked: card.submit(field.text)
            }
        }
    }
}
