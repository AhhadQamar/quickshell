// A ListView whose rows fade in and out and glide to their new places. It only shows when the
// model changes in place (ScriptModel, SyncedModel): a plain array rebuilds the whole view.
// The delegate needs a `fade` property bound into its opacity (PanelRow has one).
import QtQuick
import qs.core

ListView {
    id: root

    add: Transition {
        NumberAnimation {
            property: "fade"
            from: 0
            to: 1
            duration: Tokens.baseMs
            easing.type: Tokens.easeMove
        }
    }
    remove: Transition {
        NumberAnimation {
            property: "fade"
            to: 0
            duration: Tokens.fadeMs
            easing.type: Tokens.easeExit
        }
    }
    move: root.shift
    displaced: root.shift

    // It also finishes a fade that a move cut short
    readonly property Transition shift: Transition {
        NumberAnimation {
            property: "y"
            duration: Tokens.moveMs
            easing.type: Tokens.easeMove
        }
        NumberAnimation {
            property: "fade"
            to: 1
            duration: Tokens.baseMs
        }
    }
}
