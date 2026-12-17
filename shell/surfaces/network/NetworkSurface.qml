// The network tab: the Wi-Fi networks in range, the strongest first, the one in use
// on top. Click one to join it: a network you have used (or an open one) just
// connects, a new locked one asks for its password under the list. The bar's ruler
// under the header shows the signal of the one in use.
//
// The state and every action live in services/WifiState (it talks to nmcli). The tab
// reads the list when it opens and after every action; Scan looks again. Shortcuts
// are not printed on the tab; the "?" chip shows them (see ShortcutSheet).
//
// With Wi-Fi off the tab shows one message and the one thing to do about it (Turn on, or
// Enter, or W). Right click (or F) on a saved network asks to forget it; Settings opens
// the full network editor (Config.networkEditor).
import QtQuick
import QtQuick.Layouts
import qs.core
import qs.components
import qs.services
import qs.host

Surface {
    id: root

    readonly property int maxRows: 6
    readonly property int rowH: 36
    // The height of the "off" message: the tab keeps about the size of a short list
    readonly property int offH: 3 * (rowH + 2)
    readonly property var list: WifiState.networks
    readonly property bool showList: WifiState.radioOn && list.length > 0
    property bool showHelp: false
    property bool showPassword: false
    // The network the keyboard is on, by name: a scan can reorder the list
    property string chosen: ""
    readonly property int cursor: Math.max(0, list.findIndex(n => n.ssid === chosen))
    // The saved network whose "forget?" question is open
    property string forgetSsid: ""

    readonly property var cursorNet: cursor >= 0 && cursor < list.length ? list[cursor] : null
    readonly property var forgetNet: forgetSsid === "" ? null : (list.find(n => n.ssid === forgetSsid) ?? null)

    readonly property var shortcuts: [
        Nav.rowUpDown("Choose a network"),
        {
            "k": ["↵"],
            "d": "Join it (a new one asks for its password); with Wi-Fi off, turn it on"
        },
        {
            "k": ["F"],
            "d": "Forget a saved network"
        },
        {
            "k": ["S"],
            "d": "Scan again"
        },
        {
            "k": ["D"],
            "d": "Disconnect"
        },
        {
            "k": ["W"],
            "d": "Wi-Fi on or off"
        },
        {
            "k": ["E"],
            "d": "Open the network settings"
        },
        {
            "k": ["Esc"],
            "d": "Close, or give up on a password"
        }
    ]

    function move(step: int): void {
        if (list.length === 0)
            return;
        forgetSsid = "";
        chosen = list[(cursor + step + list.length) % list.length].ssid;
    }

    function openSettings(): void {
        WifiState.openSettings();
        root.closeRequested();
    }

    function submit(): void {
        if (pw.text !== "")
            WifiState.joinAsked(pw.text);
    }

    Component.onCompleted: WifiState.watching = true
    Component.onDestruction: WifiState.watching = false

    title: "Wi-Fi"
    kind: "tab"
    modal: true
    preferredWidth: 320
    preferredHeight: col.implicitHeight + 28

    Keys.onPressed: event => {
        const intent = Nav.read(event, false);
        if (intent === "help") {
            showHelp = !showHelp;
        } else if (showHelp || !Nav.plain(event)) {
            return;
        } else if (intent === "down" || intent === "next") {
            move(1);
        } else if (intent === "up" || intent === "prev") {
            move(-1);
        } else if (intent === "accept") {
            if (!WifiState.radioOn) {
                if (!WifiState.working)
                    WifiState.toggleRadio();
            } else if (cursorNet) {
                forgetSsid = "";
                WifiState.pick(cursorNet);
            }
        } else if (event.key === Qt.Key_F) {
            if (cursorNet && cursorNet.saved)
                forgetSsid = cursorNet.ssid;
        } else if (event.key === Qt.Key_E) {
            openSettings();
        } else if (event.key === Qt.Key_S) {
            WifiState.scan();
        } else if (event.key === Qt.Key_D) {
            WifiState.drop();
        } else if (event.key === Qt.Key_W) {
            if (!WifiState.working)
                WifiState.toggleRadio();
        } else {
            return;
        }
        event.accepted = true;
    }

    // A password is wanted: the field takes the keyboard. It is given back when the
    // question closes.
    Connections {
        target: WifiState

        function onAskingChanged(): void {
            pw.text = "";
            root.showPassword = false;
            if (WifiState.asking !== "")
                Qt.callLater(() => pw.field.forceActiveFocus());
            else
                root.forceActiveFocus();
        }
    }

    ColumnLayout {
        id: col

        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        anchors.leftMargin: Tokens.spaceXl
        anchors.rightMargin: Tokens.spaceXl
        anchors.topMargin: Tokens.spaceLg + 2
        spacing: Tokens.spaceMd

        PanelHeader {
            title: "Wi-Fi"
            status: WifiState.status
            statusColor: WifiState.working ? Tokens.accent : Tokens.dim
            helpOn: root.showHelp
            onHelpToggled: root.showHelp = !root.showHelp

            // The radio's switch: lit while it is on
            Chip {
                size: 26
                active: WifiState.radioOn
                opacity: WifiState.working ? 0.6 : 1
                onClicked: {
                    if (!WifiState.working)
                        WifiState.toggleRadio();
                }

                glyph: Component {
                    NetGlyph {
                        kind: WifiState.radioOn ? "wifi" : "none"
                        strength: 100
                    }
                }
            }
        }

        ShortcutSheet {
            visible: root.showHelp
            shortcuts: root.shortcuts
        }

        ColumnLayout {
            Layout.fillWidth: true
            visible: !root.showHelp
            spacing: Tokens.spaceMd

            Label {
                Layout.fillWidth: true
                visible: WifiState.radioOn
                elide: Text.ElideRight
                text: WifiState.current ? WifiState.current.ssid : "No Wi-Fi connection"
                color: WifiState.current ? Tokens.text : Tokens.dim
                font.pixelSize: Tokens.fsTitle
                font.weight: Font.DemiBold
            }

            // The bar's ruler as a signal meter: the ticks up to the signal are lit
            // and the marker stands on it
            BarRuler {
                Layout.fillWidth: true
                visible: WifiState.radioOn
                inset: 2
                markX: inset + (WifiState.current ? WifiState.current.signal : 0) / 100 * (width - inset * 2)
                markOpacity: WifiState.current ? 1 : 0
                fillX: WifiState.current ? markX : -1
            }

            // Wi-Fi is off: one message, and the one thing to do about it
            ColumnLayout {
                Layout.fillWidth: true
                Layout.preferredHeight: root.offH
                visible: !WifiState.radioOn
                spacing: Tokens.spaceMd

                Item {
                    Layout.fillHeight: true
                }
                Label {
                    Layout.alignment: Qt.AlignHCenter
                    text: "Wi-Fi is off"
                    color: Tokens.dim
                    font.pixelSize: Tokens.fsTitle
                    font.weight: Font.DemiBold
                }
                Label {
                    Layout.alignment: Qt.AlignHCenter
                    text: "Turn it on to see the networks around you"
                    color: Tokens.dim
                    font.pixelSize: Tokens.fsMeta
                }
                Pill {
                    Layout.alignment: Qt.AlignHCenter
                    text: WifiState.working ? "Turning on…" : "Turn on"
                    active: true
                    enabled: !WifiState.working
                    opacity: enabled ? 1 : 0.6
                    onClicked: WifiState.toggleRadio()
                }
                Item {
                    Layout.fillHeight: true
                }
            }

            SelectList {
                Layout.fillWidth: true
                Layout.preferredHeight: Math.min(root.list.length, root.maxRows) * (root.rowH + 2)
                visible: root.showList
                rowHeight: root.rowH
                model: root.list
                cursor: root.cursor
                reveal: root.reveal
                onHoverIndex: index => root.chosen = root.list[index].ssid

                delegate: PanelRow {
                    id: row

                    required property var modelData
                    readonly property bool joining: WifiState.pending === modelData.ssid
                    readonly property bool lit: modelData.inUse || joining

                    onClicked: WifiState.pick(modelData)

                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: Tokens.spaceLg
                        anchors.rightMargin: Tokens.spaceLg
                        spacing: Tokens.spaceMd

                        // The same drawn wifi as the disc: arcs lit by the signal
                        GlyphSlot {
                            tone: row.lit ? Tokens.accent : Tokens.dim

                            glyph: Component {
                                NetGlyph {
                                    kind: "wifi"
                                    strength: row.modelData.signal
                                }
                            }
                        }
                        Label {
                            Layout.fillWidth: true
                            text: row.modelData.ssid
                            elide: Text.ElideRight
                            color: row.lit ? Tokens.accent : Tokens.text
                        }
                        Label {
                            visible: row.joining
                            text: "Connecting…"
                            color: Tokens.accent
                            font.pixelSize: Tokens.fsChip
                        }
                        Label {
                            visible: row.modelData.saved && !row.modelData.inUse && !row.joining
                            text: "Saved"
                            color: Tokens.dim
                            font.pixelSize: Tokens.fsChip
                        }
                        // A locked network: the same drawn padlock as the power menu
                        LockGlyph {
                            Layout.preferredWidth: 14
                            Layout.preferredHeight: 14
                            visible: row.modelData.secure && !row.joining
                            color: Tokens.dim
                        }
                        CheckGlyph {
                            Layout.preferredWidth: 14
                            Layout.preferredHeight: 14
                            visible: row.modelData.inUse && !row.joining
                            color: Tokens.accent
                        }
                    }

                    // Right click: forget a network you have saved
                    TapHandler {
                        acceptedButtons: Qt.RightButton
                        onTapped: root.forgetSsid = !row.modelData.saved || root.forgetSsid === row.modelData.ssid ? "" : row.modelData.ssid
                    }
                }
            }

            // Nothing to list: say why
            Label {
                Layout.fillWidth: true
                Layout.preferredHeight: 56
                visible: WifiState.radioOn && !root.showList
                horizontalAlignment: Text.AlignHCenter
                verticalAlignment: Text.AlignVCenter
                text: WifiState.scanning ? "Scanning…" : "No networks found"
                color: Tokens.dim
            }

            // The password of a new locked network
            ColumnLayout {
                Layout.fillWidth: true
                visible: WifiState.asking !== ""
                spacing: Tokens.spaceSm

                Label {
                    Layout.fillWidth: true
                    elide: Text.ElideRight
                    text: "Password for " + WifiState.asking
                    color: Tokens.dim
                    font.pixelSize: Tokens.fsMeta
                }
                RowLayout {
                    Layout.fillWidth: true
                    spacing: Tokens.spaceMd

                    SearchPill {
                        id: pw

                        Layout.fillWidth: true
                        placeholder: "Password"
                        // Dots instead of letters, unless asked to show it
                        Binding {
                            target: pw.field
                            property: "echoMode"
                            value: root.showPassword ? TextInput.Normal : TextInput.Password
                        }

                        onKeyPressed: event => {
                            if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
                                root.submit();
                                event.accepted = true;
                            } else if (event.key === Qt.Key_Escape) {
                                WifiState.asking = "";
                                event.accepted = true;
                            }
                        }
                    }
                    TextAction {
                        text: root.showPassword ? "Hide" : "Show"
                        onClicked: root.showPassword = !root.showPassword
                    }
                    Pill {
                        text: "Join"
                        active: true
                        enabled: pw.text !== "" && !WifiState.working
                        opacity: enabled ? 1 : 0.4
                        onClicked: root.submit()
                    }
                }
            }

            // The "forget?" question for the network it was asked about
            RowLayout {
                Layout.fillWidth: true
                visible: root.forgetNet !== null
                spacing: Tokens.spaceSm

                Label {
                    Layout.fillWidth: true
                    elide: Text.ElideRight
                    text: root.forgetNet ? "Forget " + root.forgetNet.ssid + "?" : ""
                    color: Tokens.dim
                    font.pixelSize: Tokens.fsMeta
                }
                Pill {
                    text: "Keep"
                    onClicked: root.forgetSsid = ""
                }
                Pill {
                    text: "Forget"
                    critical: true
                    enabled: !WifiState.working
                    opacity: enabled ? 1 : 0.4
                    onClicked: {
                        WifiState.forget(root.forgetNet.ssid);
                        root.forgetSsid = "";
                    }
                }
            }

            Label {
                Layout.fillWidth: true
                visible: WifiState.error !== ""
                elide: Text.ElideRight
                text: WifiState.error
                color: Tokens.critical
                font.pixelSize: Tokens.fsMeta
            }

            RowLayout {
                Layout.fillWidth: true
                spacing: Tokens.spaceSm

                // Lit while a scan is out
                Pill {
                    visible: WifiState.radioOn
                    text: "Scan"
                    active: WifiState.scanning
                    enabled: WifiState.radioOn && !WifiState.scanning && !WifiState.working
                    opacity: enabled ? 1 : 0.4
                    onClicked: WifiState.scan()
                }
                Pill {
                    visible: WifiState.radioOn && WifiState.current !== null
                    text: "Disconnect"
                    enabled: !WifiState.working
                    opacity: enabled ? 1 : 0.4
                    onClicked: WifiState.drop()
                }
                Item {
                    Layout.fillWidth: true
                }
                Pill {
                    text: "Settings"
                    onClicked: root.openSettings()
                }
            }
        }
    }
}
