// The contract every surface fulfils. A surface declares its size and content;
// the host does the animation, clipping, input mask, focus and Escape.
import QtQuick
import qs.core

Item {
    id: root

    property string title: ""
    // "stage" grows out of the bar's middle; "tab" hangs under the item that opened it
    property string kind: "stage"
    property int preferredWidth: Tokens.stageW
    property int preferredHeight: Tokens.stageH
    // Modal surfaces close when you click outside them.
    property bool modal: false
    // How far the host has grown this surface, 0..1 (set by the host). Rows use it to
    // enter one after another while the panel opens.
    property real reveal: 0

    // The item that gets the keyboard when the surface opens (default: the surface itself)
    property Item focusItem: null

    signal closeRequested

    focus: true
    Keys.onEscapePressed: root.closeRequested()
}
