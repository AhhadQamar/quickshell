// The volume tab: master volume and mute, the output to play through, the
// applications playing, and the backlight. Kept short: a section only shows when
// there is something to choose (one output is just named under the volume).
//
// Shortcuts are not printed on the tab; the "?" chip shows them (see ShortcutSheet).
import QtQuick
import QtQuick.Layouts
import qs.core
import qs.components
import qs.services
import qs.host

Surface {
    id: root

    // The "?" chip is on: the shortcut sheet replaces the sections
    property bool showHelp: false
    // The output the keyboard is on (-1 = none yet)
    property int cursor: -1

    readonly property var shortcuts: [
        {
            "k": ["←", "→"],
            "d": "Volume down, up"
        },
        {
            "k": ["↑", "↓"],
            "d": "Choose an output"
        },
        {
            "k": ["↵"],
            "d": "Use that output"
        },
        {
            "k": ["M"],
            "d": "Mute"
        },
        {
            "k": ["Wheel"],
            "d": "Volume"
        },
        {
            "k": ["Esc"],
            "d": "Close"
        }
    ]

    // The drawn picture for an output (the row colours it)
    Component {
        id: speakerPic

        VolumeGlyph {
            level: 0.5
        }
    }
    Component {
        id: headphonesPic

        HeadphonesGlyph {}
    }
    Component {
        id: displayPic

        DisplayGlyph {}
    }

    // A section's name with a thin line running on from it
    component SectionTitle: RowLayout {
        id: section

        property string text: ""

        Layout.fillWidth: true
        spacing: Tokens.spaceMd

        Caption {
            text: section.text
        }
        Rectangle {
            Layout.fillWidth: true
            Layout.alignment: Qt.AlignVCenter
            height: 1
            color: Tokens.trackThin
        }
    }

    // One application's volume: its name and a slider. Inline, because Quickshell does
    // not resolve a sibling file in a nested folder such as surfaces/volume/.
    component AppVolumeRow: RowLayout {
        id: appRow

        required property var node

        spacing: 10

        Label {
            Layout.preferredWidth: 84
            text: Audio.appName(appRow.node)
            elide: Text.ElideRight
            color: Tokens.dim
            font.pixelSize: Tokens.fsMeta
        }
        Slider {
            Layout.fillWidth: true
            value: appRow.node.audio ? appRow.node.audio.volume : 0
            onMoved: v => Audio.setStream(appRow.node, v)
        }
    }

    function pictureOf(node): Component {
        const kind = Audio.kindOf(node);
        return kind === "headphones" ? headphonesPic : (kind === "display" ? displayPic : speakerPic);
    }

    function moveCursor(step: int): void {
        const n = Audio.outputs.length;
        if (n < 2)
            return;
        cursor = cursor < 0 ? Math.max(0, Audio.outputs.indexOf(Audio.sink)) : (cursor + step + n) % n;
    }

    title: "Volume"
    kind: "tab"
    modal: true
    preferredWidth: 288
    preferredHeight: col.implicitHeight + 28

    Keys.onLeftPressed: Audio.nudge(-1)
    Keys.onRightPressed: Audio.nudge(1)
    Keys.onUpPressed: moveCursor(-1)
    Keys.onDownPressed: moveCursor(1)
    Keys.onReturnPressed: {
        if (cursor >= 0 && cursor < Audio.outputs.length)
            Audio.pick(Audio.outputs[cursor]);
    }
    Keys.onPressed: event => {
        if (event.key === Qt.Key_M) {
            Audio.toggleMute();
            event.accepted = true;
        } else if (event.text === "?") {
            root.showHelp = !root.showHelp;
            event.accepted = true;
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
        spacing: Tokens.spaceLg

        RowLayout {
            Layout.fillWidth: true
            spacing: Tokens.spaceLg

            Chip {
                size: 28
                active: !Audio.muted
                dimmed: Audio.muted
                onClicked: Audio.toggleMute()

                glyph: Component {
                    VolumeGlyph {
                        level: Audio.volume
                        muted: Audio.muted
                    }
                }
            }
            ColumnLayout {
                Layout.fillWidth: true
                spacing: 0

                Label {
                    text: Audio.muted ? "Muted" : Math.round(Audio.volume * 100) + "%"
                    color: Audio.muted ? Tokens.dim : Tokens.text
                    font.pixelSize: Tokens.fsHero
                    font.weight: Font.DemiBold
                }
                Label {
                    Layout.fillWidth: true
                    text: Audio.sink ? Audio.parts(Audio.sink).title : "No audio output"
                    elide: Text.ElideRight
                    color: Tokens.dim
                    font.pixelSize: Tokens.fsChip
                }
            }
            Chip {
                text: "?"
                active: root.showHelp
                onClicked: root.showHelp = !root.showHelp
            }
        }

        Slider {
            Layout.fillWidth: true
            value: Audio.volume
            enabled: !Audio.muted
            onMoved: v => Audio.set(v)
        }

        ShortcutSheet {
            visible: root.showHelp
            shortcuts: root.shortcuts
        }

        ColumnLayout {
            Layout.fillWidth: true
            visible: !root.showHelp && Audio.outputs.length > 1
            spacing: Tokens.spaceSm

            SectionTitle {
                text: "Output"
            }
            Repeater {
                model: Audio.outputs

                ChoiceRow {
                    required property var modelData
                    required property int index

                    Layout.fillWidth: true
                    text: Audio.parts(modelData).title
                    detail: Audio.parts(modelData).detail
                    glyph: root.pictureOf(modelData)
                    selected: modelData === Audio.sink
                    highlighted: root.cursor === index
                    onClicked: Audio.pick(modelData)
                }
            }
        }

        ColumnLayout {
            Layout.fillWidth: true
            visible: !root.showHelp && Audio.streams.length > 0
            spacing: Tokens.spaceSm

            SectionTitle {
                text: "Applications"
            }
            Repeater {
                model: Audio.streams.slice(0, 3)

                AppVolumeRow {
                    required property var modelData

                    Layout.fillWidth: true
                    node: modelData
                }
            }
            Label {
                visible: Audio.streams.length > 3
                text: "+" + (Audio.streams.length - 3) + " more"
                color: Tokens.dim
                font.pixelSize: Tokens.fsChip
            }
        }

        ColumnLayout {
            Layout.fillWidth: true
            visible: !root.showHelp && Brightness.available
            spacing: Tokens.spaceSm

            SectionTitle {
                text: "Brightness"
            }
            Slider {
                Layout.fillWidth: true
                from: 1
                to: 100
                value: Brightness.percent
                onMoved: v => Brightness.set(v)
            }
        }
    }

    WheelHandler {
        onWheel: event => Audio.nudge(event.angleDelta.y)
    }
}
