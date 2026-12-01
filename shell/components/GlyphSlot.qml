// Holds a drawn picture (a Component, one of the *Glyph files) at a fixed size and
// colours it with `tone`. Rows use it so a picture follows the row's state.
//
// This is an Item that wraps a Loader, not a Loader itself: a Loader owns its
// implicit size (it takes it from whatever it loads), so assigning implicitWidth /
// implicitHeight on one is an error and the whole file fails to load.
import QtQuick
import qs.core

Item {
    id: root

    property Component glyph: null
    property color tone: Tokens.dim
    property int size: 16

    // A layout reads the implicit size, a plain item the width and height: give both
    implicitWidth: size
    implicitHeight: size
    width: size
    height: size

    Loader {
        id: loader

        // A Loader resizes what it loads to its own size, so the glyph fills the slot
        anchors.fill: parent
        active: root.glyph !== null
        sourceComponent: root.glyph
    }

    Binding {
        target: loader.item
        property: "color"
        value: root.tone
        when: loader.item !== null
    }
}
