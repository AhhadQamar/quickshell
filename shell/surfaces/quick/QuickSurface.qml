// Quick settings, a tab under the battery chip: four switches, volume and brightness,
// and what is playing. Each switch also leads to its full panel.
// Keyboard: the cursor walks tiles 0..3, then volume (4), brightness (5) and music (6).
import QtQuick
import QtQuick.Layouts
import qs.core
import qs.components
import qs.services
import qs.host

Surface {
    id: root

    property bool showHelp: false
    property int cursor: 0
    // The panel each tile leads to
    readonly property var panels: ["network", "bluetooth", "notifications", "nightlight"]
    // The rows below the tiles that exist right now
    readonly property var rows: [4].concat(Brightness.available ? [5] : [], Music.hasTrack ? [6] : [])

    readonly property var shortcuts: [
        Nav.rowUpDown("Move"),
        Nav.rowLeftRight("Move, or change a level"),
        {
            "k": ["↵"],
            "d": "Switch, mute or play / pause"
        },
        {
            "k": ["O"],
            "d": "Open the full panel"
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
        SurfaceState.openAt(name, SurfaceState.anchorX);
    }

    function vertical(step: int): void {
        if (cursor < 4 && cursor + 2 * step >= 0 && cursor + 2 * step < 4) {
            cursor += 2 * step;
        } else if (cursor < 4) {
            if (step > 0)
                cursor = rows[0];
        } else {
            const i = rows.indexOf(cursor) + step;
            cursor = i < 0 ? 2 : rows[Math.min(i, rows.length - 1)];
        }
    }

    function horizontal(step: int): void {
        if (cursor < 4)
            cursor = cursor - cursor % 2 + (step > 0 ? 1 : 0);
        else if (cursor === 4)
            Audio.nudge(step);
        else if (cursor === 5)
            Brightness.step(step * 5);
        else if (step > 0)
            Music.next();
        else
            Music.prev();
    }

    function walk(step: int): void {
        const all = [0, 1, 2, 3].concat(rows);
        cursor = all[(all.indexOf(cursor) + step + all.length) % all.length];
    }

    title: "Quick settings"
    kind: "tab"
    modal: true
    preferredWidth: 320
    preferredHeight: col.implicitHeight + 28

    // The radio's state is only read on demand
    Component.onCompleted: WifiState.refresh()
    onRowsChanged: if (cursor >= 4 && rows.indexOf(cursor) < 0)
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
        else if (intent === "left")
            horizontal(-1);
        else if (intent === "right")
            horizontal(1);
        else if (intent === "next")
            walk(1);
        else if (intent === "prev")
            walk(-1);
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
            compact: true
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
        anchors.leftMargin: Tokens.spaceXl
        anchors.rightMargin: Tokens.spaceXl
        anchors.topMargin: Tokens.spaceLg + 2
        spacing: Tokens.spaceMd

        PanelHeader {
            title: "Quick settings"
            status: Power.present ? Power.percent + "%" + (Power.charging ? " charging" : "") : ""
            helpOn: root.showHelp
            onHelpToggled: root.showHelp = !root.showHelp
        }

        ShortcutSheet {
            visible: root.showHelp
            shortcuts: root.shortcuts
        }

        GridLayout {
            Layout.fillWidth: true
            visible: !root.showHelp
            columns: 2
            columnSpacing: Tokens.spaceMd
            rowSpacing: Tokens.spaceMd
            uniformCellWidths: true

            QuickTile {
                Layout.fillWidth: true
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
                Layout.fillWidth: true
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
                Layout.fillWidth: true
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
                Layout.fillWidth: true
                title: "Night light"
                on: NightLight.filterOn
                detail: on ? NightLight.temperature + " K" : "Off"
                icon: Icons.night
                cursor: root.cursor === 3
                onToggled: root.toggle(3)
                onOpened: root.openPanel(3)
                onHovered: root.cursor = 3
            }
        }

        Level {
            visible: !root.showHelp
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
            visible: !root.showHelp && Brightness.available
            icon: Icons.brightness
            from: 1
            to: 100
            value: Brightness.percent
            shown: Brightness.percent + "%"
            cursor: root.cursor === 5
            onMoved: v => Brightness.set(v)
        }

        RowLayout {
            Layout.fillWidth: true
            visible: !root.showHelp && Music.hasTrack
            spacing: Tokens.spaceSm

            ColumnLayout {
                Layout.fillWidth: true
                spacing: 0

                TextLink {
                    Layout.fillWidth: true
                    maxWidth: 190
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
