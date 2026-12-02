// The Bluetooth tab: what is connected, then every device BlueZ knows (connected
// first, then paired, then nearby). Click a device to connect, disconnect or pair
// it; right click (or F) on one you have paired to forget it. The bar's ruler under
// the header shows the battery of the first connected device that reports one.
//
// The state and every action live in services/BluetoothState. The tab scans while
// it is open. Shortcuts are not printed on the tab; the "?" chip shows them (see
// ShortcutSheet).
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
    readonly property var list: BluetoothState.shown
    readonly property bool showList: BluetoothState.powered && list.length > 0
    property bool showHelp: false
    // The device the keyboard is on
    property int cursor: 0
    // The paired device whose "forget?" question is open
    property string forgetAddr: ""

    readonly property var cursorDevice: cursor >= 0 && cursor < list.length ? list[cursor] : null
    readonly property var forgetDevice: forgetAddr === "" ? null : (list.find(d => d.address === forgetAddr) ?? null)

    readonly property var shortcuts: [
        {
            "k": ["↑", "↓"],
            "d": "Choose a device"
        },
        {
            "k": ["↵"],
            "d": "Connect, disconnect or pair it"
        },
        {
            "k": ["F"],
            "d": "Forget a paired device"
        },
        {
            "k": ["S"],
            "d": "Scan, or stop scanning"
        },
        {
            "k": ["D"],
            "d": "Disconnect everything"
        },
        {
            "k": ["P"],
            "d": "Bluetooth on or off"
        },
        {
            "k": ["Esc"],
            "d": "Close"
        }
    ]

    // The drawn picture for a device (the row colours it)
    Component {
        id: headphonesPic

        HeadphonesGlyph {}
    }
    Component {
        id: speakerPic

        VolumeGlyph {
            level: 0.5
        }
    }
    Component {
        id: runePic

        BluetoothGlyph {}
    }

    function pictureOf(dev): Component {
        const kind = BluetoothState.kindOf(dev.icon);
        return kind === "headphones" ? headphonesPic : (kind === "speaker" ? speakerPic : runePic);
    }

    function move(step: int): void {
        if (list.length === 0)
            return;
        forgetAddr = "";
        cursor = (cursor + step + list.length) % list.length;
    }

    function use(dev): void {
        if (!dev)
            return;
        forgetAddr = "";
        BluetoothState.act(dev);
    }

    onListChanged: cursor = Math.max(0, Math.min(cursor, list.length - 1))
    Component.onCompleted: BluetoothState.watching = true
    // Closed: the adapter can stop looking
    Component.onDestruction: BluetoothState.watching = false

    title: "Bluetooth"
    kind: "tab"
    modal: true
    preferredWidth: 320
    preferredHeight: col.implicitHeight + 28

    Keys.onUpPressed: move(-1)
    Keys.onDownPressed: move(1)
    Keys.onReturnPressed: use(cursorDevice)
    Keys.onPressed: event => {
        if (event.key === Qt.Key_S) {
            BluetoothState.toggleScan();
        } else if (event.key === Qt.Key_D) {
            BluetoothState.dropAll();
        } else if (event.key === Qt.Key_P) {
            BluetoothState.toggle();
        } else if (event.key === Qt.Key_F) {
            if (cursorDevice && cursorDevice.paired)
                forgetAddr = cursorDevice.address;
        } else if (event.text === "?") {
            showHelp = !showHelp;
        } else {
            return;
        }
        event.accepted = true;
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
            title: "Bluetooth"
            status: BluetoothState.status
            statusColor: BluetoothState.wantAddr !== "" ? Tokens.accent : Tokens.dim
            helpOn: root.showHelp
            onHelpToggled: root.showHelp = !root.showHelp

            // The adapter's switch: lit while it is on
            Chip {
                size: 26
                active: BluetoothState.powered
                opacity: BluetoothState.present ? 1 : 0.4
                onClicked: BluetoothState.toggle()

                glyph: Component {
                    BluetoothGlyph {
                        powered: BluetoothState.powered
                        linked: BluetoothState.connected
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
                elide: Text.ElideRight
                text: BluetoothState.connected ? BluetoothState.linked[0].name + (BluetoothState.linked.length > 1 ? "  +" + (BluetoothState.linked.length - 1) : "") : (BluetoothState.powered ? "No device connected" : "Bluetooth is off")
                color: BluetoothState.connected ? Tokens.text : Tokens.dim
                font.pixelSize: Tokens.fsTitle
                font.weight: Font.DemiBold
            }

            // The bar's ruler as a battery meter. With no device that reports one,
            // the marker rests out of sight.
            BarRuler {
                Layout.fillWidth: true
                inset: 2
                markX: inset + BluetoothState.batLevel * (width - inset * 2)
                markOpacity: BluetoothState.batDev ? 1 : 0
                fillX: BluetoothState.batDev ? markX : -1
            }

            SelectList {
                Layout.fillWidth: true
                Layout.preferredHeight: Math.min(root.list.length, root.maxRows) * (root.rowH + 2)
                visible: root.showList
                rowHeight: root.rowH
                model: root.list
                cursor: root.cursor
                reveal: root.reveal
                onHoverIndex: index => root.cursor = index

                delegate: PanelRow {
                    id: row

                    required property var modelData
                    readonly property bool lit: modelData.connected || BluetoothState.busyOf(modelData)

                    onClicked: root.use(modelData)

                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: Tokens.spaceLg
                        anchors.rightMargin: Tokens.spaceLg
                        spacing: Tokens.spaceMd

                        GlyphSlot {
                            glyph: root.pictureOf(row.modelData)
                            tone: row.lit ? Tokens.accent : Tokens.dim
                        }
                        Label {
                            Layout.fillWidth: true
                            text: row.modelData.name
                            elide: Text.ElideRight
                            color: row.lit ? Tokens.accent : Tokens.text
                        }
                        Label {
                            visible: text !== ""
                            text: BluetoothState.detailOf(row.modelData)
                            color: BluetoothState.busyOf(row.modelData) ? Tokens.accent : Tokens.dim
                            font.pixelSize: Tokens.fsChip
                        }
                        CheckGlyph {
                            Layout.preferredWidth: 14
                            Layout.preferredHeight: 14
                            visible: row.modelData.connected && !BluetoothState.busyOf(row.modelData)
                            color: Tokens.accent
                        }
                    }

                    // Right click: forget a device you have paired
                    TapHandler {
                        acceptedButtons: Qt.RightButton
                        onTapped: root.forgetAddr = !row.modelData.paired || root.forgetAddr === row.modelData.address ? "" : row.modelData.address
                    }
                }
            }

            // Nothing to list: say why
            Label {
                Layout.fillWidth: true
                Layout.preferredHeight: 56
                visible: !root.showList
                horizontalAlignment: Text.AlignHCenter
                verticalAlignment: Text.AlignVCenter
                text: !BluetoothState.present ? "No Bluetooth adapter" : (!BluetoothState.powered ? "Bluetooth is off" : (BluetoothState.scanning ? "Looking for devices…" : "No devices"))
                color: Tokens.dim
            }

            // The "forget?" question for the device it was asked about
            RowLayout {
                Layout.fillWidth: true
                visible: root.forgetDevice !== null
                spacing: Tokens.spaceSm

                Label {
                    Layout.fillWidth: true
                    elide: Text.ElideRight
                    text: root.forgetDevice ? "Forget " + root.forgetDevice.name + "?" : ""
                    color: Tokens.dim
                    font.pixelSize: Tokens.fsMeta
                }
                Pill {
                    text: "Keep"
                    onClicked: root.forgetAddr = ""
                }
                Pill {
                    text: "Forget"
                    critical: true
                    onClicked: {
                        BluetoothState.forget(root.forgetDevice);
                        root.forgetAddr = "";
                    }
                }
            }

            Label {
                Layout.fillWidth: true
                visible: BluetoothState.error !== ""
                wrapMode: Text.WordWrap
                text: BluetoothState.error
                color: Tokens.critical
                font.pixelSize: Tokens.fsMeta
            }

            RowLayout {
                Layout.fillWidth: true
                spacing: Tokens.spaceSm

                // Stop turns into Scan and back: it is on while the tab is open
                Pill {
                    text: BluetoothState.scanning ? "Stop" : "Scan"
                    active: BluetoothState.scanning
                    enabled: BluetoothState.powered
                    opacity: enabled ? 1 : 0.4
                    onClicked: BluetoothState.toggleScan()
                }
                Pill {
                    visible: BluetoothState.connected
                    text: "Disconnect"
                    enabled: BluetoothState.wantAddr === ""
                    opacity: enabled ? 1 : 0.4
                    onClicked: BluetoothState.dropAll()
                }
                Item {
                    Layout.fillWidth: true
                }
            }
        }
    }
}
