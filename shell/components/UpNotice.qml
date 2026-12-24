// One thing to know before updating: a tinted strip with a dot, the sentence and, when
// there is something to do about it, a button.
import QtQuick
import QtQuick.Layouts
import qs.core

Rectangle {
    id: root

    property string text: ""
    property bool bad: false
    property string action: ""
    property bool armed: false

    readonly property color tone: bad ? Tokens.critical : Tokens.warn

    signal triggered

    Layout.fillWidth: true
    implicitHeight: Math.max(34, line.implicitHeight + 2 * Tokens.spaceMd)
    radius: Tokens.rowR
    color: Qt.alpha(tone, 0.10)

    RowLayout {
        anchors.fill: parent
        anchors.leftMargin: Tokens.spaceLg
        anchors.rightMargin: Tokens.spaceSm
        spacing: Tokens.spaceMd

        Rectangle {
            Layout.preferredWidth: 6
            Layout.preferredHeight: 6
            radius: 3
            color: root.tone
        }
        Label {
            id: line

            Layout.fillWidth: true
            text: root.text
            wrapMode: Text.Wrap
            font.pixelSize: Tokens.fsMeta
        }
        TextButton {
            visible: root.action !== ""
            compact: true
            danger: root.armed
            text: root.armed ? "Press again" : root.action
            onClicked: root.triggered()
        }
    }
}
