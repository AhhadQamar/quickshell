// The power menu: lock, log out, suspend, reboot, shut down. Reboot and shut down are
// drawn in the critical colour and need a second press, with a line running down the
// time left to confirm.
//
// Shortcuts are not printed here; the "?" chip shows them (see ShortcutSheet).
import QtQuick
import QtQuick.Layouts
import qs.core
import qs.components
import qs.services
import qs.host

Surface {
    id: root

    readonly property var actions: Session.actions
    readonly property int confirmMs: 3000
    property bool showHelp: false
    property int cursor: 0
    // The critical action waiting for its second press (-1 = none)
    property int armed: -1
    // 1 → 0 while armed
    property real left: 0

    readonly property var shortcuts: [
        {
            "k": ["↑", "↓"],
            "d": "Choose (also J, K, Tab)"
        },
        {
            "k": ["↵"],
            "d": "Run it; press again to confirm"
        },
        {
            "k": ["1", "…", "5"],
            "d": "Jump to an action"
        },
        {
            "k": ["Esc"],
            "d": "Close"
        }
    ]

    title: "Power"
    modal: true
    preferredWidth: 360
    preferredHeight: showHelp ? 250 : 20 + 30 + 14 + actions.length * 42 + 22

    function choose(i: int): void {
        cursor = i;
        const a = actions[i];
        if (a.critical && armed !== i) {
            armed = i;
            left = 1;
            drain.restart();
            return;
        }
        drain.stop();
        Session.run(a);
        root.closeRequested();
    }

    function move(step: int): void {
        cursor = (cursor + step + actions.length) % actions.length;
        disarm();
    }

    function disarm(): void {
        armed = -1;
        left = 0;
        drain.stop();
    }

    NumberAnimation {
        id: drain

        target: root
        property: "left"
        from: 1
        to: 0
        duration: root.confirmMs
        onStopped: {
            if (root.left <= 0)
                root.armed = -1;
        }
    }

    Keys.onPressed: event => {
        if (event.key === Qt.Key_Down || event.key === Qt.Key_J || event.key === Qt.Key_Tab) {
            move(1);
        } else if (event.key === Qt.Key_Up || event.key === Qt.Key_K || event.key === Qt.Key_Backtab) {
            move(-1);
        } else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
            choose(cursor);
        } else if (event.key === Qt.Key_Question) {
            showHelp = !showHelp;
        } else if (event.key >= Qt.Key_1 && event.key < Qt.Key_1 + actions.length) {
            choose(event.key - Qt.Key_1);
        } else {
            return;
        }
        event.accepted = true;
    }

    ColumnLayout {
        anchors.fill: parent
        anchors.leftMargin: 24
        anchors.rightMargin: 24
        anchors.topMargin: 20
        spacing: 0

        RowLayout {
            Layout.fillWidth: true
            Layout.preferredHeight: 30

            Label {
                Layout.fillWidth: true
                text: "Power"
                font.pixelSize: Tokens.fsTitle
                font.weight: Font.DemiBold
            }
            Chip {
                size: 26
                text: "?"
                active: root.showHelp
                onClicked: root.showHelp = !root.showHelp
            }
        }

        ShortcutSheet {
            visible: root.showHelp
            Layout.topMargin: Tokens.spaceXl
            shortcuts: root.shortcuts
        }

        ColumnLayout {
            visible: !root.showHelp
            Layout.fillWidth: true
            Layout.topMargin: Tokens.spaceLg
            spacing: 2

            Repeater {
                model: root.actions

                delegate: Rectangle {
                    id: row

                    required property int index
                    required property var modelData
                    readonly property bool current: root.cursor === index
                    readonly property bool waiting: root.armed === index
                    readonly property color tone: modelData.critical ? Tokens.critical : (current ? Tokens.accent : Tokens.dim)

                    Layout.fillWidth: true
                    Layout.preferredHeight: 40
                    radius: Tokens.rowR
                    color: current ? (modelData.critical ? Qt.alpha(Tokens.critical, Tokens.tintAlpha) : Tokens.rowFill) : (area.containsMouse ? Tokens.hoverFill : "transparent")
                    border.width: 1
                    border.color: current ? tone : "transparent"

                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: 12
                        anchors.rightMargin: 12
                        spacing: 12

                        Icon {
                            Layout.preferredWidth: 20
                            text: row.modelData.icon
                            tint: row.tone
                        }
                        Label {
                            Layout.fillWidth: true
                            text: row.waiting ? row.modelData.label + " · press again" : row.modelData.label
                            font.weight: Font.Medium
                            color: row.modelData.critical ? Tokens.critical : Tokens.text
                        }
                        Caption {
                            text: String(row.index + 1)
                        }
                    }

                    // Time left to confirm
                    Rectangle {
                        visible: row.waiting
                        anchors.left: parent.left
                        anchors.right: parent.right
                        anchors.bottom: parent.bottom
                        anchors.leftMargin: 12
                        anchors.rightMargin: 12
                        anchors.bottomMargin: 3
                        height: 2
                        radius: 1
                        color: Tokens.trackThin

                        Rectangle {
                            width: parent.width * root.left
                            height: parent.height
                            radius: 1
                            color: Tokens.critical
                        }
                    }

                    MouseArea {
                        id: area

                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onEntered: {
                            if (root.cursor !== row.index) {
                                root.cursor = row.index;
                                root.disarm();
                            }
                        }
                        onClicked: root.choose(row.index)
                    }
                }
            }
        }

        Item {
            Layout.fillHeight: true
        }
    }
}
