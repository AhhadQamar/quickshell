// The night light tab: the temperature as a ruler drawn in the colours the screen will take,
// the four presets under it, and an On / Off button. Drives `hyprsunset` (services/NightLight).
// Built like the volume tab: a PanelHeader, then the content; "?" shows the shortcuts.
import QtQuick
import QtQuick.Layouts
import qs.core
import qs.components
import qs.services
import qs.host

Surface {
    id: root

    readonly property var nl: NightLight
    property bool showHelp: false
    // The colour the screen is taking, gliding to each new one
    property color tone: nl.tint

    Behavior on tone {
        ColorAnimation {
            duration: Tokens.baseMs
        }
    }

    readonly property var shortcuts: [
        Nav.rowLeftRight("Warmer, cooler by 100 K"),
        Nav.rowUpDown("Next preset"),
        {
            "k": ["1", "–", "4"],
            "d": "A preset"
        },
        {
            "k": ["Space"],
            "d": "Switch on or off"
        },
        {
            "k": ["Wheel"],
            "d": "Adjust on the scale"
        },
        {
            "k": ["Esc"],
            "d": "Close"
        }
    ]

    title: "Night light"
    kind: "tab"
    modal: true
    preferredWidth: 340
    preferredHeight: col.implicitHeight + 28

    Keys.onPressed: event => {
        const intent = Nav.read(event, false);
        const k = event.key;
        if (intent === "help") {
            root.showHelp = !root.showHelp;
        } else if (root.showHelp) {
            return;
        } else if (intent === "left") {
            nl.setTemperature(nl.temperature - nl.step);
        } else if (intent === "right") {
            nl.setTemperature(nl.temperature + nl.step);
        } else if (intent === "up" || intent === "prev") {
            nl.stepPreset(-1);
        } else if (intent === "down" || intent === "next") {
            nl.stepPreset(1);
        } else if (intent === "accept" || (Nav.plain(event) && k === Qt.Key_Space)) {
            nl.togglePower();
        } else if (Nav.plain(event) && k >= Qt.Key_1 && k < Qt.Key_1 + nl.presets.length) {
            nl.setTemperature(nl.presets[k - Qt.Key_1].temp);
        } else {
            return;
        }
        event.accepted = true;
    }

    // A wash of the screen's colour from the top, so the panel shows what the filter is doing
    Rectangle {
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        height: 120
        opacity: nl.filterOn ? 1 : 0
        gradient: Gradient {
            GradientStop {
                position: 0
                color: Qt.alpha(root.tone, 0.16)
            }
            GradientStop {
                position: 1
                color: Qt.alpha(root.tone, 0)
            }
        }

        Behavior on opacity {
            NumberAnimation {
                duration: Tokens.moveMs
            }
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
            title: "Night light"
            helpOn: root.showHelp
            onHelpToggled: root.showHelp = !root.showHelp

            TextButton {
                compact: true
                primary: nl.filterOn
                text: nl.filterOn ? "On" : "Off"
                onClicked: nl.togglePower()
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

            // The temperature and what it is called, on one line
            RowLayout {
                Layout.fillWidth: true
                spacing: Tokens.spaceLg

                Label {
                    Layout.fillWidth: true
                    text: nl.temperature + " K"
                    color: nl.filterOn ? root.tone : Tokens.dim
                    font.pixelSize: Tokens.fsDisplay
                    font.weight: Font.Light
                    font.letterSpacing: -1
                }
                Label {
                    text: nl.filterOn ? nl.name : "Off"
                    color: Tokens.dim
                    font.pixelSize: Tokens.fsTitle
                    font.weight: Font.DemiBold
                }
            }

            NightScale {
                Layout.fillWidth: true
                from: nl.minTemp
                to: nl.maxTemp
                value: nl.temperature
                stepSize: nl.step
                on: nl.filterOn
                marks: nl.presets.map(p => p.temp)
                onMoved: t => nl.slide(t)
                onReleased: nl.slideEnd()
            }

            RowLayout {
                Layout.fillWidth: true

                Caption {
                    text: nl.minTemp + " K  ·  warm"
                }
                Item {
                    Layout.fillWidth: true
                }
                Caption {
                    text: "cool  ·  " + nl.maxTemp + " K"
                }
            }

            RowLayout {
                Layout.fillWidth: true
                spacing: Tokens.spaceSm

                Repeater {
                    model: nl.presets

                    delegate: PickChip {
                        required property var modelData
                        required property int index

                        Layout.fillWidth: true
                        text: modelData.label
                        selected: nl.filterOn && nl.activeIndex === index
                        tone: Kelvin.at(modelData.temp)
                        onClicked: nl.setTemperature(modelData.temp)
                    }
                }
            }
        }
    }
}
