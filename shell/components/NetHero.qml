// The network in use, at the head of the Wi-Fi tab: its picture, name and signal, the
// ruler as a signal meter, what is moving over it, its address, and what can be done.
import QtQuick
import QtQuick.Layouts
import qs.core

ColumnLayout {
    id: root

    property string name: ""
    property int strength: 0
    property string detail: ""
    property string down: ""
    property string up: ""
    // Writes a speed, for the graph's labels
    property alias format: graph.format
    property string address: ""
    property bool saved: false
    property bool busy: false

    signal copyAddress
    signal forget
    signal disconnect

    spacing: Tokens.spaceMd

    function addSample(down: real, up: real): void {
        graph.add(down, up);
    }

    // Another network starts its own history
    onNameChanged: graph.clear()

    RowLayout {
        Layout.fillWidth: true
        spacing: Tokens.spaceXl

        IconPlate {
            plate: 44
            round: true
            glowReach: 8
            glyph: Component {
                NetGlyph {
                    kind: "wifi"
                    strength: root.strength
                }
            }
        }
        ColumnLayout {
            Layout.fillWidth: true
            spacing: Tokens.spaceXs

            Label {
                Layout.fillWidth: true
                text: root.name
                elide: Text.ElideRight
                font.pixelSize: Tokens.fsTitle
                font.weight: Font.DemiBold
            }
            Caption {
                text: root.detail
            }
        }
        Label {
            text: root.strength + "%"
            color: Tokens.accent
            font.pixelSize: Tokens.fsHero
            font.weight: Font.DemiBold
        }
    }

    SpeedGraph {
        id: graph

        Layout.fillWidth: true
    }

    RowLayout {
        Layout.fillWidth: true
        spacing: Tokens.spaceSm

        Fact {
            name: "Down"
            key: Tokens.accent
            value: root.down
        }
        Fact {
            name: "Up"
            key: Tokens.dim
            value: root.up
        }
        // Click the address to copy it
        Fact {
            visible: root.address !== ""
            name: "Address"
            value: root.address
            clickable: true
            onClicked: root.copyAddress()
        }
    }

    RowLayout {
        Layout.fillWidth: true
        spacing: Tokens.spaceXl

        Item {
            Layout.fillWidth: true
        }
        Pill {
            visible: root.saved
            text: "Forget"
            enabled: !root.busy
            onClicked: root.forget()
        }
        Pill {
            text: "Disconnect"
            active: true
            enabled: !root.busy
            onClicked: root.disconnect()
        }
    }

    component Fact: Rectangle {
        id: fact

        property string name: ""
        property string value: ""
        property bool clickable: false
        // The colour of this fact's line in the graph, if it has one
        property color key: "transparent"
        property bool copied: false

        signal clicked

        Layout.fillWidth: true
        Layout.preferredWidth: 1
        implicitHeight: facts.implicitHeight + 2 * Tokens.spaceSm
        radius: Tokens.rowR
        color: clickable && area.containsMouse ? Tokens.hoverFill : Tokens.fill

        ColumnLayout {
            id: facts

            anchors.left: parent.left
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            anchors.leftMargin: Tokens.spaceMd
            anchors.rightMargin: Tokens.spaceMd
            spacing: 1

            RowLayout {
                spacing: Tokens.spaceSm

                Rectangle {
                    visible: fact.key.a > 0
                    implicitWidth: 6
                    implicitHeight: 6
                    radius: 3
                    color: fact.key
                }
                Caption {
                    text: fact.copied ? "Copied" : fact.name
                    color: fact.copied ? Tokens.accent : Tokens.dim
                }
            }
            Label {
                Layout.fillWidth: true
                text: fact.value
                elide: Text.ElideRight
                font.pixelSize: Tokens.fsMeta
                font.weight: Font.DemiBold
                font.features: {
                    "tnum": 1
                }
            }
        }
        MouseArea {
            id: area

            anchors.fill: parent
            enabled: fact.clickable
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: {
                fact.clicked();
                fact.copied = true;
                again.restart();
            }
        }
        Timer {
            id: again

            interval: 1200
            onTriggered: fact.copied = false
        }
    }
}
