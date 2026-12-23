// Holds `target` invisible for `delay` ms, then fades it in. Put one beside the animation
// that brings a card in, to make its parts arrive one after another instead of all at
// once. The first step pins the opacity at 0 right away, so nothing flickers while it waits.
import QtQuick
import qs.core

SequentialAnimation {
    id: root

    property Item target: null
    property int delay: 60

    NumberAnimation {
        target: root.target
        property: "opacity"
        from: 0
        to: 0
        duration: Tokens.ms(root.delay)
    }
    NumberAnimation {
        target: root.target
        property: "opacity"
        to: 1
        duration: Tokens.baseMs
        easing.type: Tokens.easeMove
    }
}
