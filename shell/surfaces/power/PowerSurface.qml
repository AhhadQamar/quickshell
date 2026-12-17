// The power menu: lock, log out, suspend, reboot, shut down. Log out, reboot and shut
// down are drawn in the critical colour and need a second press, with a line running down the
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
    property real timeLeft: 0
    readonly property bool onCritical: actions[cursor] ? actions[cursor].critical : false

    readonly property var shortcuts: [
        Nav.rowUpDown("Choose"),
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

    // The drawn picture for each action (the row colours it)
    Component {
        id: lockPic

        LockGlyph {}
    }
    Component {
        id: logoutPic

        LogoutGlyph {}
    }
    Component {
        id: suspendPic

        SuspendGlyph {}
    }
    Component {
        id: rebootPic

        RebootGlyph {}
    }
    Component {
        id: powerPic

        PowerGlyph {}
    }

    function pictureOf(label: string): Component {
        return label === "Lock" ? lockPic : (label === "Log out" ? logoutPic : (label === "Suspend" ? suspendPic : (label === "Reboot" ? rebootPic : powerPic)));
    }

    title: "Power"
    modal: true
    preferredWidth: 320
    preferredHeight: Tokens.panelPad * 2 + Tokens.headerH + Tokens.spaceLg + actions.length * (Tokens.rowH + 2)

    function choose(i: int): void {
        cursor = i;
        const a = actions[i];
        if (a.critical && armed !== i) {
            armed = i;
            timeLeft = 1;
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
        timeLeft = 0;
        drain.stop();
    }

    NumberAnimation {
        id: drain

        target: root
        property: "timeLeft"
        from: 1
        to: 0
        duration: root.confirmMs
        onStopped: {
            if (root.timeLeft <= 0)
                root.armed = -1;
        }
    }

    Keys.onPressed: event => {
        const intent = Nav.read(event, false);
        if (intent === "help") {
            showHelp = !showHelp;
        } else if (showHelp) {
            // The actions are under the shortcut sheet: Enter or 1-5 must not run one unseen
            return;
        } else if (event.isAutoRepeat && (intent === "accept" || event.key >= Qt.Key_1 && event.key <= Qt.Key_9)) {
            // A held key must not arm an action and then confirm it by itself
            event.accepted = true;
            return;
        } else if (intent === "down" || intent === "next" || intent === "right") {
            move(1);
        } else if (intent === "up" || intent === "prev" || intent === "left") {
            move(-1);
        } else if (intent === "accept") {
            choose(cursor);
        } else if (Nav.plain(event) && event.key >= Qt.Key_1 && event.key < Qt.Key_1 + actions.length) {
            choose(event.key - Qt.Key_1);
        } else {
            return;
        }
        event.accepted = true;
    }

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: Tokens.panelPad
        spacing: 0

        PanelHeader {
            title: "Power"
            helpOn: root.showHelp
            onHelpToggled: root.showHelp = !root.showHelp
        }

        Item {
            Layout.fillWidth: true
            Layout.fillHeight: true
            Layout.topMargin: Tokens.spaceLg

            SelectList {
                anchors.fill: parent
                opacity: root.showHelp ? 0 : 1
                visible: opacity > 0.01
                model: root.actions
                cursor: root.cursor
                reveal: root.reveal
                // A dangerous action turns the highlight red
                glideFill: root.onCritical ? Qt.alpha(Tokens.critical, Tokens.tintAlpha) : Tokens.rowFill
                glideBorder: root.onCritical ? Tokens.critical : Tokens.accent
                onHoverIndex: index => {
                    if (root.cursor !== index) {
                        root.cursor = index;
                        root.disarm();
                    }
                }

                Behavior on opacity {
                    NumberAnimation {
                        duration: Tokens.fadeMs
                    }
                }

                delegate: PanelRow {
                    id: row

                    required property var modelData
                    readonly property bool waiting: root.armed === index
                    readonly property color tone: modelData.critical ? Tokens.critical : (current ? Tokens.accent : Tokens.dim)

                    onClicked: root.choose(index)

                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: Tokens.spaceLg
                        anchors.rightMargin: Tokens.spaceLg
                        spacing: Tokens.spaceLg

                        GlyphSlot {
                            size: 18
                            glyph: root.pictureOf(row.modelData.label)
                            tone: row.tone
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
                        anchors.leftMargin: Tokens.spaceLg
                        anchors.rightMargin: Tokens.spaceLg
                        anchors.bottomMargin: 3
                        height: 2
                        radius: 1
                        color: Tokens.trackThin

                        Rectangle {
                            width: parent.width * root.timeLeft
                            height: parent.height
                            radius: 1
                            color: Tokens.critical
                        }
                    }
                }
            }

            ShortcutSheet {
                anchors.left: parent.left
                anchors.top: parent.top
                anchors.topMargin: Tokens.spaceMd
                opacity: root.showHelp ? 1 : 0
                visible: opacity > 0.01
                shortcuts: root.shortcuts

                Behavior on opacity {
                    NumberAnimation {
                        duration: Tokens.fadeMs
                    }
                }
            }
        }
    }
}
