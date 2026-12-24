// A soft card that groups related controls in quick settings. It is as tall as what is
// put in it, and fades up as the panel grows (`at` staggers one card after another).
import QtQuick
import QtQuick.Layouts
import qs.core

Rectangle {
    id: root

    // The panel's reveal, 0..1, and this card's place in the order
    property real reveal: 1
    property int at: 0
    property int gap: Tokens.spaceXs
    default property alias content: column.data

    Layout.fillWidth: true
    implicitHeight: column.implicitHeight + 2 * Tokens.spaceMd
    radius: Tokens.rowR
    color: Tokens.well
    border.width: 1
    border.color: Tokens.outline
    opacity: Math.max(0, Math.min(1, reveal * 3 - at * 0.5))

    ColumnLayout {
        id: column

        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        anchors.margins: Tokens.spaceMd
        spacing: root.gap
    }
}
