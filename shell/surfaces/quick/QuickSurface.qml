// Quick settings, a tab under the battery chip: the battery on its ruler, four switch tiles
// two by two, volume and brightness, and what is playing. Each tile leads to its full panel.
// Keyboard: the cursor is on a tile (0..3), volume (4), brightness (5) or music (6).
import QtQuick
import QtQuick.Layouts
import Quickshell.Widgets
import qs.core
import qs.components
import qs.services
import qs.host

Surface {
    id: root

    property bool showHelp: false
    property int cursor: 0
    // The tile column the cursor was last in, so going back up returns to it
    property int column: 0
    // The panel each tile leads to
    readonly property var panels: ["network", "bluetooth", "notifications", "nightlight"]
    // Every row that exists right now, top to bottom
    readonly property var rows: [0, 1, 2, 3, 4].concat(Brightness.available ? [5] : [], Music.hasTrack ? [6] : [])

    // "3 h 10 min left", or "" while UPower has no estimate
    readonly property string estimate: {
        const m = Math.round(Power.timeLeft / 60);
        if (m <= 0)
            return Power.charging ? "Charging" : "";
        const span = (m >= 60 ? Math.floor(m / 60) + " h " : "") + m % 60 + " min";
        return span + (Power.charging ? " to full" : " left");
    }

    readonly property var shortcuts: [
        Nav.rowUpDown("Move"),
        Nav.rowLeftRight("Across tiles; change a level or track"),
        {
            "k": ["↵"],
            "d": "Switch, mute or play / pause"
        },
        {
            "k": ["O"],
            "d": "Open the panel (also → on a right tile)"
        },
        {
            "k": ["Esc"],
            "d": "Close"
        }
    ]

    function toggle(index: int): void {
        if (index === 0)
            WifiState.toggleRadio();
        else if (index === 1)
            BluetoothState.toggle();
        else if (index === 2)
            NotificationServer.toggleDnd();
        else if (index === 3)
            NightLight.togglePower();
        else if (index === 4)
            Audio.toggleMute();
        else if (index === 6)
            Music.playPause();
    }

    function openPanel(index: int): void {
        const name = index < 4 ? panels[index] : (index === 6 ? "music" : "volume");
        // No position of ours: the panel hangs under its own disc
        SurfaceState.open(name);
    }

    // Tab: every control in turn
    function walk(step: int): void {
        cursor = rows[(rows.indexOf(cursor) + step + rows.length) % rows.length];
    }

    // Up and down: by tile row, then control by control
    function vertical(step: int): void {
        const last = rows[rows.length - 1];
        if (cursor < 4) {
            const next = cursor + 2 * step;
            cursor = next < 0 ? last : (next > 3 ? 4 : next);
        } else if (cursor === 4 && step < 0)
            cursor = 2 + column;
        else if (cursor === last && step > 0)
            cursor = column;
        else
            walk(step);
    }

    function horizontal(step: int): void {
        // Past the right-hand tile is its "›": it opens that panel
        if (cursor < 4) {
            if (step > 0 && cursor % 2 === 1)
                openPanel(cursor);
            else if (step > 0)
                cursor++;
            else if (cursor % 2 === 1)
                cursor--;
        } else if (cursor === 4)
            Audio.nudge(step);
        else if (cursor === 5)
            Brightness.step(step * 5);
        else if (cursor === 6 && step > 0)
            Music.next();
        else if (cursor === 6)
            Music.prev();
    }

    title: "Quick settings"
    kind: "tab"
    modal: true
    preferredWidth: 340
    preferredHeight: col.implicitHeight + 2 * Tokens.spaceLg + 4

    // The radio's state is only read on demand
    Component.onCompleted: WifiState.refresh()
    onCursorChanged: if (cursor < 4)
        column = cursor % 2
    onRowsChanged: if (rows.indexOf(cursor) < 0)
        cursor = 4

    Keys.onPressed: event => {
        const intent = Nav.read(event, false);
        if (intent === "help")
            root.showHelp = !root.showHelp;
        else if (root.showHelp)
            return;
        else if (intent === "up")
            vertical(-1);
        else if (intent === "down")
            vertical(1);
        else if (intent === "prev")
            walk(-1);
        else if (intent === "next")
            walk(1);
        else if (intent === "left")
            horizontal(-1);
        else if (intent === "right")
            horizontal(1);
        else if (intent === "accept")
            toggle(cursor);
        else if (Nav.plain(event) && event.key === Qt.Key_O)
            openPanel(cursor);
        else
            return;
        event.accepted = true;
    }

    // A level: its picture (click runs `picked`), the ruler and the number
    component Level: RowLayout {
        id: level

        property string icon: ""
        property alias glyph: mark.glyph
        property alias value: ruler.value
        property alias from: ruler.from
        property alias to: ruler.to
        property string shown: ""
        property bool cursor: false

        signal picked
        signal moved(real value)

        Layout.fillWidth: true
        spacing: Tokens.spaceMd

        Chip {
            id: mark

            size: 26
            icon: level.icon
            active: level.cursor
            onClicked: level.picked()
        }
        Slider {
            id: ruler

            Layout.fillWidth: true
            onMoved: v => level.moved(v)
        }
        Caption {
            Layout.preferredWidth: 40
            horizontalAlignment: Text.AlignRight
            text: level.shown
        }
    }

    ColumnLayout {
        id: col

        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        anchors.leftMargin: Tokens.spaceLg
        anchors.rightMargin: Tokens.spaceLg
        anchors.topMargin: Tokens.spaceLg + 2
        spacing: Tokens.spaceMd

        PanelHeader {
            title: "Quick settings"
            helpOn: root.showHelp
            onHelpToggled: root.showHelp = !root.showHelp
        }

        ShortcutSheet {
            visible: root.showHelp
            shortcuts: root.shortcuts
        }

        // The battery: a big number, the estimate and the ruler
        Card {
            visible: !root.showHelp && Power.present
            reveal: root.reveal

            RowLayout {
                Layout.fillWidth: true
                Layout.leftMargin: Tokens.spaceSm
                Layout.rightMargin: Tokens.spaceSm

                Label {
                    Layout.fillWidth: true
                    text: Power.percent + "%"
                    font.pixelSize: Tokens.fsDisplay
                    font.weight: Font.DemiBold
                }
                ColumnLayout {
                    spacing: 0

                    Caption {
                        Layout.alignment: Qt.AlignRight
                        text: Power.charging ? "Charging" : "Battery"
                        color: Power.charging ? Tokens.accent : Tokens.dim
                    }
                    Label {
                        Layout.alignment: Qt.AlignRight
                        text: root.estimate
                        font.pixelSize: Tokens.fsMeta
                    }
                }
            }
            BatteryRuler {
                Layout.fillWidth: true
                Layout.leftMargin: Tokens.spaceSm
                Layout.rightMargin: Tokens.spaceSm
                level: Power.level
                labelled: false
                captioned: false
            }
        }

        GridLayout {
            visible: !root.showHelp
            Layout.fillWidth: true
            columns: 2
            rowSpacing: Tokens.spaceMd
            columnSpacing: Tokens.spaceMd

            QuickTile {
                reveal: root.reveal
                title: "Wi-Fi"
                on: WifiState.radioOn
                detail: !on ? "Off" : (Network.kind === "wifi" ? Network.label : "On")
                cursor: root.cursor === 0
                onToggled: root.toggle(0)
                onOpened: root.openPanel(0)
                onHovered: root.cursor = 0
                glyph: Component {
                    NetGlyph {
                        kind: Network.kind === "wifi" ? "wifi" : "none"
                        strength: Network.strength
                    }
                }
            }
            QuickTile {
                reveal: root.reveal
                title: "Bluetooth"
                on: BluetoothState.powered
                detail: !on ? "Off" : (BluetoothState.connected ? BluetoothState.linked[0].name : "On")
                cursor: root.cursor === 1
                onToggled: root.toggle(1)
                onOpened: root.openPanel(1)
                onHovered: root.cursor = 1
                glyph: Component {
                    BluetoothGlyph {
                        powered: BluetoothState.powered
                        linked: BluetoothState.connected
                    }
                }
            }
            QuickTile {
                reveal: root.reveal
                title: "Do not disturb"
                on: NotificationServer.doNotDisturb
                detail: on ? "On" : "Off"
                cursor: root.cursor === 2
                onToggled: root.toggle(2)
                onOpened: root.openPanel(2)
                onHovered: root.cursor = 2
                glyph: Component {
                    BellGlyph {
                        dnd: NotificationServer.doNotDisturb
                    }
                }
            }
            QuickTile {
                reveal: root.reveal
                title: "Night light"
                on: NightLight.filterOn
                detail: on ? NightLight.temperature + " K" : "Off"
                cursor: root.cursor === 3
                onToggled: root.toggle(3)
                onOpened: root.openPanel(3)
                onHovered: root.cursor = 3
                icon: Icons.night
            }
        }

        Card {
            visible: !root.showHelp
            reveal: root.reveal
            at: 2
            gap: Tokens.spaceMd

            Level {
                glyph: Component {
                    VolumeGlyph {
                        level: Audio.volume
                        muted: Audio.muted
                    }
                }
                value: Audio.volume
                shown: Audio.muted ? "Muted" : Math.round(Audio.volume * 100) + "%"
                cursor: root.cursor === 4
                onPicked: Audio.toggleMute()
                onMoved: v => Audio.set(v)
            }
            Level {
                visible: Brightness.available
                glyph: Component {
                    BrightnessGlyph {
                        level: Brightness.percent / 100
                    }
                }
                from: 1
                to: 100
                value: Brightness.percent
                shown: Brightness.percent + "%"
                cursor: root.cursor === 5
                onMoved: v => Brightness.set(v)
            }
        }

        Card {
            visible: !root.showHelp && Music.hasTrack
            reveal: root.reveal
            at: 3

            RowLayout {
                Layout.fillWidth: true
                Layout.leftMargin: Tokens.spaceSm
                spacing: Tokens.spaceSm

                ClippingRectangle {
                    Layout.preferredWidth: 38
                    Layout.preferredHeight: 38
                    radius: Tokens.spaceMd
                    color: Tokens.fill

                    Label {
                        anchors.centerIn: parent
                        visible: art.status !== Image.Ready
                        text: "♪"
                        color: Tokens.dim
                    }
                    Image {
                        id: art

                        anchors.fill: parent
                        source: Music.cover
                        fillMode: Image.PreserveAspectCrop
                        asynchronous: true
                        sourceSize.width: 96
                        sourceSize.height: 96
                    }
                }
                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 0

                    TextLink {
                        Layout.fillWidth: true
                        maxWidth: 140
                        plain: true
                        text: Music.title
                        onClicked: root.openPanel(6)
                    }
                    Caption {
                        Layout.fillWidth: true
                        elide: Text.ElideRight
                        text: Music.artist
                    }
                }
                Chip {
                    size: 26
                    icon: Icons.prev
                    onClicked: Music.prev()
                }
                Chip {
                    size: 26
                    icon: Music.playing ? Icons.pause : Icons.play
                    active: root.cursor === 6
                    onClicked: Music.playPause()
                }
                Chip {
                    size: 26
                    icon: Icons.next
                    onClicked: Music.next()
                }
            }
        }
    }
}
