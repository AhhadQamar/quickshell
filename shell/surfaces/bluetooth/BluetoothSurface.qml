// The Bluetooth tab: what is connected, then every device BlueZ knows (connected
// first, then paired, then nearby). Click a device to connect, disconnect or pair
// it; right click (or F) on one you have paired to forget it. The device that is
// connected gets a card of its own (its battery in large figures); the bar's ruler
// under it shows that battery, or, with nothing connected, sweeps its needle to
// and fro while the adapter is scanning.
//
// The state and every action live in services/BluetoothState. The tab scans while
// it is open. Shortcuts are not printed on the tab; the "?" chip shows them (see
// ShortcutSheet).
import QtQuick
import Quickshell
import QtQuick.Layouts
import qs.core
import qs.components
import qs.services
import qs.host

Surface {
    id: root

    readonly property int maxRows: 5
    readonly property int rowH: 36
    // Everything but the device on the card
    readonly property var list: BluetoothState.shown.filter(d => d !== heroDevice)
    readonly property bool showList: BluetoothState.powered && list.length > 0
    property bool showHelp: false
    // The device the keyboard is on, by address: the list reorders as devices change
    property string chosen: ""
    readonly property int cursor: Math.max(0, list.findIndex(d => d.address === chosen))
    // The paired device whose "forget?" question is open
    property string forgetAddr: ""

    // The device the card shows: the one whose battery the ruler follows, else the first connected
    readonly property var heroDevice: BluetoothState.batDev ?? (BluetoothState.connected ? BluetoothState.linked[0] : null)
    readonly property bool sweeping: BluetoothState.scanning && !BluetoothState.batDev
    // The needle while sweeping: 0..1 along the ruler, to and fro
    property real sweep: 0

    readonly property var cursorDevice: cursor >= 0 && cursor < list.length ? list[cursor] : null
    readonly property var forgetDevice: forgetAddr === "" ? null : (BluetoothState.shown.find(d => d.address === forgetAddr) ?? null)

    readonly property var shortcuts: [
        Nav.rowUpDown("Choose a device"),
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
    Component {
        id: offPic

        BluetoothGlyph {
            powered: false
        }
    }

    function kindName(dev): string {
        const kind = BluetoothState.kindOf(dev ? dev.icon : "");
        return kind === "headphones" ? "Headphones" : (kind === "speaker" ? "Speaker" : "Device");
    }

    function pictureOf(dev): Component {
        const kind = BluetoothState.kindOf(dev.icon);
        return kind === "headphones" ? headphonesPic : (kind === "speaker" ? speakerPic : runePic);
    }

    function move(step: int): void {
        if (list.length === 0)
            return;
        forgetAddr = "";
        chosen = list[(cursor + step + list.length) % list.length].address;
    }

    function use(dev): void {
        if (!dev)
            return;
        forgetAddr = "";
        BluetoothState.act(dev);
    }

    SequentialAnimation on sweep {
        running: root.sweeping && !Tokens.reduceMotion
        loops: Animation.Infinite

        NumberAnimation {
            to: 1
            duration: Tokens.ms(1400)
            easing.type: Easing.InOutSine
        }
        NumberAnimation {
            to: 0
            duration: Tokens.ms(1400)
            easing.type: Easing.InOutSine
        }
    }

    Component.onCompleted: BluetoothState.watching = true
    // Closed: the adapter can stop looking
    Component.onDestruction: BluetoothState.watching = false

    title: "Bluetooth"
    kind: "tab"
    modal: true
    preferredWidth: 360
    preferredHeight: col.implicitHeight + 28

    Keys.onPressed: event => {
        const intent = Nav.read(event, false);
        if (intent === "help") {
            showHelp = !showHelp;
        } else if (showHelp || !Nav.plain(event)) {
            // The list is under the shortcut sheet: its keys do nothing then
            return;
        } else if (intent === "down" || intent === "next") {
            move(1);
        } else if (intent === "up" || intent === "prev") {
            move(-1);
        } else if (intent === "accept") {
            use(cursorDevice);
        } else if (event.key === Qt.Key_S) {
            BluetoothState.toggleScan();
        } else if (event.key === Qt.Key_D) {
            BluetoothState.dropAll();
        } else if (event.key === Qt.Key_P) {
            BluetoothState.toggle();
        } else if (event.key === Qt.Key_F) {
            if (cursorDevice && cursorDevice.paired)
                forgetAddr = cursorDevice.address;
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

            // The device that is connected, with its battery in large figures
            RowLayout {
                Layout.fillWidth: true
                visible: root.heroDevice !== null
                spacing: Tokens.spaceXl

                IconPlate {
                    plate: 44
                    round: true
                    glowReach: 10
                    glyph: root.heroDevice ? root.pictureOf(root.heroDevice) : null
                }
                ColumnLayout {
                    Layout.fillWidth: true
                    Layout.alignment: Qt.AlignVCenter
                    spacing: Tokens.spaceXs

                    Label {
                        Layout.fillWidth: true
                        text: root.heroDevice ? root.heroDevice.name : ""
                        elide: Text.ElideRight
                        font.pixelSize: Tokens.fsTitle
                        font.weight: Font.DemiBold
                    }
                    Caption {
                        text: root.kindName(root.heroDevice) + (BluetoothState.linked.length > 1 ? "  ·  +" + (BluetoothState.linked.length - 1) + " more" : "")
                    }
                }
                Label {
                    visible: BluetoothState.batDev !== null
                    text: Math.round(BluetoothState.batLevel * 100) + "%"
                    color: Tokens.accent
                    font.pixelSize: Tokens.fsHero
                    font.weight: Font.DemiBold
                }
            }

            Label {
                Layout.fillWidth: true
                visible: root.heroDevice === null && BluetoothState.powered
                elide: Text.ElideRight
                text: "No device connected"
                color: Tokens.dim
                font.pixelSize: Tokens.fsTitle
                font.weight: Font.DemiBold
            }

            // The bar's ruler: the battery of the connected device; while scanning with
            // nothing connected, the needle sweeps to and fro. Otherwise it rests out of sight.
            BarRuler {
                Layout.fillWidth: true
                flat: true
                inset: 1
                glide: BluetoothState.batDev !== null
                markX: inset + (BluetoothState.batDev ? BluetoothState.batLevel : root.sweep) * (width - inset * 2)
                markOpacity: BluetoothState.batDev || root.sweeping ? 1 : 0
                fillX: BluetoothState.batDev ? markX : -1
            }

            // What can be done with the device on the card
            RowLayout {
                Layout.fillWidth: true
                visible: root.heroDevice !== null
                spacing: Tokens.spaceXl

                Item {
                    Layout.fillWidth: true
                }
                Pill {
                    visible: BluetoothState.linked.length > 1
                    text: "Disconnect all"
                    onClicked: BluetoothState.dropAll()
                }
                Pill {
                    visible: root.heroDevice?.paired ?? false
                    text: "Forget"
                    onClicked: root.forgetAddr = root.heroDevice.address
                }
                Pill {
                    text: "Disconnect"
                    active: true
                    enabled: BluetoothState.wantAddr === ""
                    onClicked: root.use(root.heroDevice)
                }
            }

            SectionTitle {
                text: root.heroDevice ? "Other devices" : "Devices"
                visible: BluetoothState.powered

                Pill {
                    text: BluetoothState.scanning ? "Stop scanning" : "Scan"
                    active: BluetoothState.scanning
                    onClicked: BluetoothState.toggleScan()
                }
            }

            SelectList {
                Layout.fillWidth: true
                Layout.preferredHeight: Math.min(root.list.length, root.maxRows) * (root.rowH + 2)
                visible: root.showList
                rowHeight: root.rowH
                model: ScriptModel {
                    values: root.list
                    objectProp: "address"
                }
                cursor: root.cursor
                reveal: root.reveal
                onHoverIndex: index => root.chosen = root.list[index].address
                highlight: WashHighlight {}

                delegate: PanelRow {
                    id: row

                    required property var modelData
                    readonly property bool lit: modelData.connected || BluetoothState.busyOf(modelData)
                    readonly property string detail: BluetoothState.detailOf(modelData)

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
                        // A device you can pair is a small pill; the rest is quiet text
                        Tag {
                            visible: row.detail === "Pair"
                            text: row.detail
                        }
                        Label {
                            visible: text !== "" && row.detail !== "Pair"
                            text: row.detail
                            color: BluetoothState.busyOf(row.modelData) ? Tokens.accent : Tokens.dim
                            font.pixelSize: Tokens.fsChip
                        }
                        Led {
                            visible: row.modelData.connected && !BluetoothState.busyOf(row.modelData)
                            on: true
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
            ColumnLayout {
                Layout.fillWidth: true
                Layout.preferredHeight: 84
                visible: !root.showList
                spacing: Tokens.spaceMd

                Item {
                    Layout.fillHeight: true
                }
                GlyphSlot {
                    Layout.alignment: Qt.AlignHCenter
                    size: 28
                    glyph: BluetoothState.powered ? runePic : offPic
                    tone: Tokens.dim
                }
                Label {
                    Layout.fillWidth: true
                    horizontalAlignment: Text.AlignHCenter
                    text: !BluetoothState.present ? "No Bluetooth adapter" : (!BluetoothState.powered ? "Bluetooth is off" : (BluetoothState.scanning ? "Looking for devices…" : (root.heroDevice ? "No other devices" : "No devices")))
                    color: Tokens.dim
                }
                Pill {
                    active: true
                    Layout.alignment: Qt.AlignHCenter
                    visible: BluetoothState.present && !BluetoothState.powered
                    text: "Turn on"
                    onClicked: BluetoothState.toggle()
                }
                Item {
                    Layout.fillHeight: true
                }
            }

            // The "forget?" question for the device it was asked about
            RowLayout {
                Layout.fillWidth: true
                visible: root.forgetDevice !== null
                spacing: Tokens.spaceXl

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
        }
    }
}
